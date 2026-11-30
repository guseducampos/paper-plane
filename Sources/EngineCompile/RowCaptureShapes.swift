import EngineBytecode
import EngineIR

private let maximumCapturedShapeDepth = 12

extension ModuleCompiler {
    func capturedShape(of type: TypeRef, comparedByEquality: Bool, depth: Int = 0) -> CapturedShape {
        guard depth < maximumCapturedShapeDepth else { return .unknown }
        let next = depth + 1
        switch resolved.resolved(type) {
        case .int, .bool:
            return .word
        case .double, .date:
            return comparedByEquality ? .real : .word
        case .uuid, .range:
            return .structure([CapturedPart(offset: DescribedStride(raw: 0, ref: 0), shape: .word), CapturedPart(offset: DescribedStride(raw: 1, ref: 0), shape: .word)])
        case .string, .substring, .character:
            return .text
        case .array(let element):
            let byEquality = comparedByEquality || isEquatable(element)
            return .array(element: capturedShape(of: element, comparedByEquality: byEquality, depth: next), stride: capturedStride(of: element))
        case .sequence(.set, let element):
            return .unordered(element: capturedShape(of: element, comparedByEquality: true, depth: next), stride: capturedStride(of: element))
        case .sequence(.dictionary, let pair):
            guard case .structure(let pairDeclaration) = resolved.resolved(pair), pairDeclaration.fields.count == 2 else { return .unknown }
            let byEquality = comparedByEquality || isEquatable(pairDeclaration.fields[1].type)
            return .unordered(element: fieldShapes(of: pairDeclaration, comparedByEquality: byEquality, depth: next), stride: capturedStride(of: pair))
        case .optional(let wrapped):
            let byEquality = comparedByEquality || (!isPlainData(wrapped) && isEquatable(wrapped))
            return .optional(capturedShape(of: wrapped, comparedByEquality: byEquality, depth: next))
        case .structure(let declaration) where declaration.isClass:
            return declaration.declaredEquality == .none ? .object : .unknown
        case .structure(let declaration):
            return structureShape(declaration, type: type, comparedByEquality: comparedByEquality, depth: next)
        case .enumeration(let declaration):
            return enumerationShape(declaration, type: type, comparedByEquality: comparedByEquality, depth: next)
        case .stateBox(let value):
            return .box(capturedShape(of: value, comparedByEquality: false, depth: next), stride: capturedStride(of: value))
        case .function:
            comparesClosures = true
            return .closure
        default:
            return .unknown
        }
    }

    private func structureShape(_ declaration: StructDecl, type: TypeRef, comparedByEquality: Bool, depth: Int) -> CapturedShape {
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

    private func fieldShapes(of declaration: StructDecl, comparedByEquality: Bool, depth: Int) -> CapturedShape {
        let parts = declaration.fields.enumerated().map { index, field in
            CapturedPart(offset: capturedOffset(layouts.fieldOffset(declaration, index)), shape: fieldShape(field, comparedByEquality: comparedByEquality, depth: depth))
        }
        return .structure(parts.filter { $0.shape != .unknown })
    }

    private func fieldShape(_ field: StructField, comparedByEquality: Bool, depth: Int) -> CapturedShape {
        if case .stateBox = resolved.resolved(field.type), field.isFocusState || field.storedSettingKey != nil || field.isBindable {
            return .unknown
        }
        return capturedShape(of: field.type, comparedByEquality: comparedByEquality, depth: depth)
    }

    private func enumerationShape(_ declaration: EnumDecl, type: TypeRef, comparedByEquality: Bool, depth: Int) -> CapturedShape {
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
        let cases = declaration.cases.map { enumCase in
            enumCase.payload.indices.map { index in
                CapturedPart(
                    offset: capturedOffset(layouts.payloadOffset(declaration, caseIndex: enumCase.index, field: index)),
                    shape: capturedShape(of: enumCase.payload[index].type, comparedByEquality: byEquality, depth: depth)
                )
            }.filter { $0.shape != .unknown }
        }
        return .enumeration(cases)
    }

    func isPlainData(_ type: TypeRef) -> Bool {
        var visited: Set<ObjectIdentifier> = []
        return isPlainData(type, visited: &visited)
    }

    private func isPlainData(_ type: TypeRef, visited: inout Set<ObjectIdentifier>) -> Bool {
        switch resolved.resolved(type) {
        case .int, .double, .bool, .date, .uuid, .range:
            return true
        case .optional(let wrapped):
            return isPlainData(wrapped, visited: &visited)
        case .structure(let declaration) where !declaration.isClass:
            guard visited.insert(ObjectIdentifier(declaration)).inserted else { return false }
            return declaration.fields.allSatisfy { isPlainData($0.type, visited: &visited) }
        case .enumeration(let declaration) where !declaration.isExistentialError && !declaration.isProtocolExistential:
            guard visited.insert(ObjectIdentifier(declaration)).inserted else { return false }
            return declaration.cases.allSatisfy { $0.payload.allSatisfy { isPlainData($0.type, visited: &visited) } }
        default:
            return false
        }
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
        var parts: [CapturedPart] = []
        let captured = function.captures.filter { $0.localFunction?.isStaticallyCallable != true && $0 !== function.selfReference }
        for variable in captured {
            let size: Layout
            let shape: CapturedShape
            if variable.isBoxed {
                size = .refSlot
                shape = .object
            } else {
                size = layouts.layout(of: variable.type)
                shape = capturedShape(of: variable.type, comparedByEquality: false)
            }
            if compared?.contains(ObjectIdentifier(variable)) ?? true, shape != .unknown {
                parts.append(CapturedPart(offset: capturedOffset(offset), shape: shape))
            }
            offset = offset + size
        }
        return parts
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
