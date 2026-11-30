import EngineBytecode
import EngineIR

private let maximumCapturedShapeDepth = 12

struct CapturedShapeKey: Hashable {
    let type: TypeRef
    let comparedByEquality: Bool
    let depth: Int
}

struct CapturedShapeEntry {
    let shape: CapturedShape
    let holdsLiveValues: Bool

    static let unknown = CapturedShapeEntry(shape: .unknown, holdsLiveValues: false)
}

struct PartsInCollectionOrder {
    private var plain: [CapturedPart] = []
    private var live: [CapturedPart] = []

    var holdsLiveValues: Bool { !live.isEmpty }
    var ordered: [CapturedPart] { plain + live }

    mutating func append(_ part: CapturedPart, holdsLiveValues: Bool) {
        if holdsLiveValues {
            live.append(part)
        } else {
            plain.append(part)
        }
    }
}

extension ModuleCompiler {
    func capturedShape(of type: TypeRef, comparedByEquality: Bool, depth: Int = 0) -> CapturedShape {
        capturedShapeEntry(of: type, comparedByEquality: comparedByEquality, depth: depth).shape
    }

    private func capturedShapeEntry(of type: TypeRef, comparedByEquality: Bool, depth: Int) -> CapturedShapeEntry {
        guard depth < maximumCapturedShapeDepth else { return .unknown }
        let key = CapturedShapeKey(type: type, comparedByEquality: comparedByEquality, depth: depth)
        if let cached = capturedShapes[key] { return cached }
        let entry = buildCapturedShape(of: type, comparedByEquality: comparedByEquality, depth: depth + 1)
        capturedShapes[key] = entry
        return entry
    }

    private func buildCapturedShape(of type: TypeRef, comparedByEquality: Bool, depth next: Int) -> CapturedShapeEntry {
        switch resolved.resolved(type) {
        case .int, .bool:
            return CapturedShapeEntry(shape: .word, holdsLiveValues: false)
        case .double, .date:
            return CapturedShapeEntry(shape: comparedByEquality ? .real : .word, holdsLiveValues: false)
        case .uuid, .range:
            let words = [CapturedPart(offset: DescribedStride(raw: 0, ref: 0), shape: .word), CapturedPart(offset: DescribedStride(raw: 1, ref: 0), shape: .word)]
            return CapturedShapeEntry(shape: .structure(words), holdsLiveValues: false)
        case .string, .substring, .character:
            return CapturedShapeEntry(shape: .text, holdsLiveValues: false)
        case .array(let element):
            let byEquality = comparedByEquality || isEquatable(element)
            let elementEntry = capturedShapeEntry(of: element, comparedByEquality: byEquality, depth: next)
            let stride = capturedStride(of: element)
            guard elementEntry.holdsLiveValues else {
                return CapturedShapeEntry(shape: .array(element: elementEntry.shape, stride: stride), holdsLiveValues: false)
            }
            return CapturedShapeEntry(shape: .arrayOfLiveValues(element: elementEntry.shape, stride: stride), holdsLiveValues: true)
        case .sequence(.set, let element):
            let elementEntry = capturedShapeEntry(of: element, comparedByEquality: true, depth: next)
            guard !elementEntry.holdsLiveValues else { return .unknown }
            return CapturedShapeEntry(shape: .unordered(element: elementEntry.shape, stride: capturedStride(of: element)), holdsLiveValues: false)
        case .sequence(.dictionary, let pair):
            guard case .structure(let pairDeclaration) = resolved.resolved(pair), pairDeclaration.fields.count == 2 else { return .unknown }
            let byEquality = comparedByEquality || isEquatable(pairDeclaration.fields[1].type)
            let pairEntry = fieldShapes(of: pairDeclaration, comparedByEquality: byEquality, depth: next)
            guard !pairEntry.holdsLiveValues else { return .unknown }
            return CapturedShapeEntry(shape: .unordered(element: pairEntry.shape, stride: capturedStride(of: pair)), holdsLiveValues: false)
        case .optional(let wrapped):
            let byEquality = comparedByEquality || (!isPlainData(wrapped) && isEquatable(wrapped))
            let wrappedEntry = capturedShapeEntry(of: wrapped, comparedByEquality: byEquality, depth: next)
            return CapturedShapeEntry(shape: .optional(wrappedEntry.shape), holdsLiveValues: wrappedEntry.holdsLiveValues)
        case .structure(let declaration) where declaration.isClass:
            return declaration.declaredEquality == .none ? CapturedShapeEntry(shape: .object, holdsLiveValues: false) : .unknown
        case .structure(let declaration):
            return structureShape(declaration, type: type, comparedByEquality: comparedByEquality, depth: next)
        case .enumeration(let declaration):
            return enumerationShape(declaration, type: type, comparedByEquality: comparedByEquality, depth: next)
        case .stateBox(let value):
            let valueEntry = capturedShapeEntry(of: value, comparedByEquality: false, depth: next)
            return CapturedShapeEntry(shape: .box(valueEntry.shape, stride: capturedStride(of: value)), holdsLiveValues: true)
        case .function:
            comparesClosures = true
            return CapturedShapeEntry(shape: .closure, holdsLiveValues: true)
        default:
            return .unknown
        }
    }

    private func structureShape(_ declaration: StructDecl, type: TypeRef, comparedByEquality: Bool, depth: Int) -> CapturedShapeEntry {
        if isPlainData(type), !comparedByEquality {
            return fieldShapes(of: declaration, comparedByEquality: false, depth: depth)
        }
        switch declaration.declaredEquality {
        case .custom:
            return .unknown
        case .synthesized:
            return fieldShapes(of: declaration, comparedByEquality: true, depth: depth)
        case .none:
            return fieldShapes(of: declaration, comparedByEquality: comparedByEquality, depth: depth)
        }
    }

    private func fieldShapes(of declaration: StructDecl, comparedByEquality: Bool, depth: Int) -> CapturedShapeEntry {
        var parts = PartsInCollectionOrder()
        for (index, field) in declaration.fields.enumerated() {
            let entry = fieldShape(field, comparedByEquality: comparedByEquality, depth: depth)
            guard entry.shape != .unknown else { continue }
            parts.append(CapturedPart(offset: capturedOffset(layouts.fieldOffset(declaration, index)), shape: entry.shape), holdsLiveValues: entry.holdsLiveValues)
        }
        return CapturedShapeEntry(shape: .structure(parts.ordered), holdsLiveValues: parts.holdsLiveValues)
    }

    private func fieldShape(_ field: StructField, comparedByEquality: Bool, depth: Int) -> CapturedShapeEntry {
        if case .stateBox = resolved.resolved(field.type), field.isFocusState || field.storedSettingKey != nil || field.isBindable {
            return .unknown
        }
        return capturedShapeEntry(of: field.type, comparedByEquality: comparedByEquality, depth: depth)
    }

    private func enumerationShape(_ declaration: EnumDecl, type: TypeRef, comparedByEquality: Bool, depth: Int) -> CapturedShapeEntry {
        guard !declaration.isExistentialError, !declaration.isProtocolExistential else { return .unknown }
        let byEquality: Bool
        if isPlainData(type), !comparedByEquality {
            byEquality = false
        } else {
            switch declaration.declaredEquality {
            case .custom: return .unknown
            case .synthesized: byEquality = true
            case .none: byEquality = comparedByEquality
            }
        }
        var holdsLiveValues = false
        let cases = declaration.cases.map { enumCase in
            var parts = PartsInCollectionOrder()
            for index in enumCase.payload.indices {
                let entry = capturedShapeEntry(of: enumCase.payload[index].type, comparedByEquality: byEquality, depth: depth)
                guard entry.shape != .unknown else { continue }
                parts.append(CapturedPart(offset: capturedOffset(layouts.payloadOffset(declaration, caseIndex: enumCase.index, field: index)), shape: entry.shape), holdsLiveValues: entry.holdsLiveValues)
            }
            holdsLiveValues = holdsLiveValues || parts.holdsLiveValues
            return parts.ordered
        }
        return CapturedShapeEntry(shape: .enumeration(cases), holdsLiveValues: holdsLiveValues)
    }

    func isPlainData(_ type: TypeRef) -> Bool {
        var inProgress: Set<ObjectIdentifier> = []
        return isPlainData(type, inProgress: &inProgress)
    }

    private func isPlainData(_ type: TypeRef, inProgress: inout Set<ObjectIdentifier>) -> Bool {
        switch resolved.resolved(type) {
        case .int, .double, .bool, .date, .uuid, .range:
            return true
        case .optional(let wrapped):
            return isPlainData(wrapped, inProgress: &inProgress)
        case .structure(let declaration) where !declaration.isClass:
            return isPlainDeclaration(ObjectIdentifier(declaration), inProgress: &inProgress) { inProgress in
                declaration.fields.allSatisfy { isPlainData($0.type, inProgress: &inProgress) }
            }
        case .enumeration(let declaration) where !declaration.isExistentialError && !declaration.isProtocolExistential:
            return isPlainDeclaration(ObjectIdentifier(declaration), inProgress: &inProgress) { inProgress in
                declaration.cases.allSatisfy { $0.payload.allSatisfy { isPlainData($0.type, inProgress: &inProgress) } }
            }
        default:
            return false
        }
    }

    private func isPlainDeclaration(
        _ declaration: ObjectIdentifier, inProgress: inout Set<ObjectIdentifier>, members: (inout Set<ObjectIdentifier>) -> Bool
    ) -> Bool {
        if let known = plainDeclarations[declaration] { return known }
        guard inProgress.insert(declaration).inserted else { return false }
        let plain = members(&inProgress)
        inProgress.remove(declaration)
        plainDeclarations[declaration] = plain
        return plain
    }

    func isEquatable(_ type: TypeRef) -> Bool {
        switch resolved.resolved(type) {
        case .int, .double, .bool, .date, .uuid, .range, .string, .substring, .character, .sequence(.set, _):
            return true
        case .optional(let wrapped), .array(let wrapped):
            return isEquatable(wrapped)
        case .sequence(.dictionary, let pair):
            guard case .structure(let declaration) = resolved.resolved(pair), declaration.fields.count == 2 else { return false }
            return isEquatable(declaration.fields[1].type)
        case .structure(let declaration):
            return !declaration.isClass && declaration.declaredEquality != .none
        case .enumeration(let declaration):
            return declaration.declaredEquality != .none || !declaration.hasPayloads
        default:
            return false
        }
    }

    func capturedStride(of type: TypeRef) -> DescribedStride {
        let size = layouts.layout(of: type)
        return DescribedStride(raw: size.raw, ref: size.ref)
    }

    func capturedOffset(_ offset: Layout) -> DescribedStride {
        DescribedStride(raw: offset.raw, ref: offset.ref)
    }

    func closureCaptureComparisons() -> [Int: RowCaptureComparison] {
        guard comparesClosures else { return [:] }
        var comparisons: [Int: RowCaptureComparison] = [:]
        for (index, function) in resolved.functions.enumerated() where !function.captures.isEmpty {
            comparisons[index] = RowCaptureComparison(parts: capturedParts(of: function, comparing: nil))
        }
        return comparisons
    }

    func capturedParts(of function: FunctionDecl, comparing compared: Set<ObjectIdentifier>?) -> [CapturedPart] {
        var offset = Layout.empty
        var parts = PartsInCollectionOrder()
        let captured = function.captures.filter { $0.localFunction?.isStaticallyCallable != true && $0 !== function.selfReference }
        for variable in captured {
            let size: Layout
            let entry: CapturedShapeEntry
            if variable.isBoxed {
                size = .refSlot
                entry = CapturedShapeEntry(shape: .object, holdsLiveValues: false)
            } else {
                size = layouts.layout(of: variable.type)
                entry = capturedShapeEntry(of: variable.type, comparedByEquality: false, depth: 0)
            }
            if compared?.contains(ObjectIdentifier(variable)) ?? true, entry.shape != .unknown {
                parts.append(CapturedPart(offset: capturedOffset(offset), shape: entry.shape), holdsLiveValues: entry.holdsLiveValues)
            }
            offset = offset + size
        }
        return parts.ordered
    }

    func rowCaptureComparison(_ comparison: RowCaptureComparison) -> Int {
        rowCaptureComparisons.append(comparison)
        return rowCaptureComparisons.count - 1
    }
}

extension FunctionEmitter {
    func rowCaptureComparison(of rows: LazyRows) -> Int {
        let compared = Set(rows.comparedCaptures.map(ObjectIdentifier.init))
        return module.rowCaptureComparison(RowCaptureComparison(parts: module.capturedParts(of: rows.builder, comparing: compared)))
    }
}
