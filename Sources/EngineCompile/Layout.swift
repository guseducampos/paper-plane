import EngineIR

let maximumSlots = 1 << 40
let maximumValueSlots = 1 << 14

struct Layout: Equatable {
    var raw: Int
    var ref: Int

    static let empty = Layout(raw: 0, ref: 0)
    static let rawSlot = Layout(raw: 1, ref: 0)
    static let refSlot = Layout(raw: 0, ref: 1)

    var total: Int {
        raw + ref
    }

    static func + (lhs: Layout, rhs: Layout) -> Layout {
        Layout(raw: min(lhs.raw + rhs.raw, maximumSlots), ref: min(lhs.ref + rhs.ref, maximumSlots))
    }
}

struct Slots: Equatable {
    var raw: Int
    var ref: Int

    func advanced(by layout: Layout) -> Slots {
        Slots(raw: raw + layout.raw, ref: ref + layout.ref)
    }
}

final class LayoutTable {
    private let program: ResolvedProgram
    private var structs: [StructDecl: (size: Layout, offsets: [Layout])] = [:]
    private var enums: [EnumDecl: (size: Layout, offsets: [[Layout]])] = [:]
    private(set) var oversizedType: TypeRef?
    private var nilableStructs: [StructDecl: Bool] = [:]

    init(program: ResolvedProgram) {
        self.program = program
    }

    func layout(of type: TypeRef) -> Layout {
        let size = unboundedLayout(of: type)
        guard size.total <= maximumValueSlots else {
            oversizedType = program.resolved(type)
            return .empty
        }
        return size
    }

    private func unboundedLayout(of type: TypeRef) -> Layout {
        switch program.resolved(type) {
        case .int, .double, .bool, .date:
            .rawSlot
        case .uuid:
            Layout(raw: 2, ref: 0)
        case .string, .array, .function, .view, .stateBox, .swiftUIValue, .substring, .character, .sequence:
            .refSlot
        case .range:
            Layout(raw: 2, ref: 0)
        case .void, .variable:
            .empty
        case .optional(let wrapped):
            Layout.rawSlot + unboundedLayout(of: wrapped)
        case .structure(let declaration) where declaration.isClass:
            .refSlot
        case .structure(let declaration):
            structLayout(declaration).size
        case .enumeration(let declaration):
            enumLayout(declaration).size
        }
    }

    func objectLayout(_ declaration: StructDecl) -> Layout {
        structLayout(declaration.classStorage ?? declaration).size
    }

    func canHoldNilReference(_ type: TypeRef) -> Bool {
        switch program.resolved(type) {
        case .optional:
            return true
        case .enumeration:
            return layout(of: type).ref > 0
        case .structure(let declaration) where declaration.isClass:
            return false
        case .structure(let declaration):
            if let known = nilableStructs[declaration] { return known }
            nilableStructs[declaration] = false
            let result = declaration.fields.contains { canHoldNilReference($0.type) }
            nilableStructs[declaration] = result
            return result
        default:
            return false
        }
    }

    func sharesRepresentation(_ given: TypeRef, _ expected: TypeRef) -> Bool {
        switch (program.resolved(given), program.resolved(expected)) {
        case (.function(let givenParameters, let givenResult), .function(let expectedParameters, let expectedResult)):
            return givenParameters.count == expectedParameters.count
                && zip(givenParameters, expectedParameters).allSatisfy { sharesRepresentation($0, $1) }
                && sharesRepresentation(givenResult, expectedResult)
        case (.function, _), (_, .function):
            return false
        default:
            return layout(of: given) == layout(of: expected)
        }
    }

    func storageSize(_ declaration: StructDecl) -> Layout {
        structLayout(declaration).size
    }

    func fieldOffset(_ declaration: StructDecl, _ index: Int) -> Layout {
        structLayout(declaration).offsets[index]
    }

    func payloadOffset(_ declaration: EnumDecl, caseIndex: Int, field: Int) -> Layout {
        enumLayout(declaration).offsets[caseIndex][field]
    }

    private func structLayout(_ declaration: StructDecl) -> (size: Layout, offsets: [Layout]) {
        if let cached = structs[declaration] { return cached }
        var offset = Layout.empty
        var offsets: [Layout] = []
        offsets.reserveCapacity(declaration.fields.count)
        for field in declaration.fields {
            offsets.append(offset)
            offset = offset + unboundedLayout(of: field.type)
        }
        let result = (offset, offsets)
        structs[declaration] = result
        return result
    }

    private func enumLayout(_ declaration: EnumDecl) -> (size: Layout, offsets: [[Layout]]) {
        if let cached = enums[declaration] { return cached }
        var largest = Layout.empty
        var offsets: [[Layout]] = []
        offsets.reserveCapacity(declaration.cases.count)
        for enumCase in declaration.cases {
            var offset = Layout.rawSlot
            var caseOffsets: [Layout] = []
            caseOffsets.reserveCapacity(enumCase.payload.count)
            for field in enumCase.payload {
                caseOffsets.append(offset)
                offset = offset + unboundedLayout(of: field.type)
            }
            offsets.append(caseOffsets)
            largest = Layout(raw: max(largest.raw, offset.raw), ref: max(largest.ref, offset.ref))
        }
        let size = Layout(raw: max(largest.raw, 1), ref: largest.ref)
        let result = (size, offsets)
        enums[declaration] = result
        return result
    }
}
