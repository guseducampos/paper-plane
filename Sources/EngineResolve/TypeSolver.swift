import EngineIR

enum TypeVariableKind {
    case general
    case integerLiteral
    case floatLiteral
}

private let maximumPairUnificationDepth = 64

struct SolverMark {
    let trailCount: Int
    let nonDefaultLiterals: Int
    let optionalPromotions: Int
}

final class TypeSolver {
    private(set) var bindings: [TypeRef?] = []
    private var kinds: [TypeVariableKind] = []
    private var trail: [Int] = []
    private var poisoned: Set<Int> = []
    private(set) var nonDefaultLiterals = 0
    var optionalPromotions = 0
    var structuralPairs: Set<ObjectIdentifier> = []
    var keyValuePairs: Set<ObjectIdentifier> = []
    let inoutMarker = StructDecl(name: "inout")
    private var pairUnificationDepth = 0
    private var occursDepth = 0

    var variableCount: Int {
        bindings.count
    }

    func fresh(_ kind: TypeVariableKind = .general) -> TypeRef {
        bindings.append(nil)
        kinds.append(kind)
        return .variable(TypeVariable(index: bindings.count - 1))
    }

    func freshPoison() -> TypeRef {
        let type = fresh()
        if case .variable(let variable) = type {
            poisoned.insert(variable.index)
        }
        return type
    }

    func shallow(_ type: TypeRef) -> TypeRef {
        var current = type
        while case .variable(let variable) = current, let bound = bindings[variable.index] {
            current = bound
        }
        return current
    }

    func isPoisoned(_ type: TypeRef) -> Bool {
        if case .variable(let variable) = shallow(type) {
            return poisoned.contains(variable.index)
        }
        return false
    }

    func isUnresolved(_ type: TypeRef) -> Bool {
        switch shallow(type) {
        case .variable:
            true
        case .array(let element), .sequence(_, let element):
            isUnresolved(element)
        case .optional(let wrapped), .stateBox(let wrapped):
            isUnresolved(wrapped)
        case .function(let parameters, let result):
            parameters.contains(where: isUnresolved) || isUnresolved(result)
        default:
            false
        }
    }

    func isLiteralVariable(_ type: TypeRef) -> Bool {
        guard case .variable(let variable) = shallow(type) else { return false }
        return kinds[variable.index] != .general
    }

    func isIntegerLiteralVariable(_ type: TypeRef) -> Bool {
        guard case .variable(let variable) = shallow(type) else { return false }
        return kinds[variable.index] == .integerLiteral
    }

    func mark() -> SolverMark {
        SolverMark(trailCount: trail.count, nonDefaultLiterals: nonDefaultLiterals, optionalPromotions: optionalPromotions)
    }

    func rollback(to mark: SolverMark) {
        while trail.count > mark.trailCount {
            bindings[trail.removeLast()] = nil
        }
        nonDefaultLiterals = mark.nonDefaultLiterals
        optionalPromotions = mark.optionalPromotions
    }

    func applyLiteralDefaults(from start: Int) {
        for index in start..<bindings.count where bindings[index] == nil {
            switch kinds[index] {
            case .general:
                break
            case .integerLiteral:
                bind(index, to: .int)
            case .floatLiteral:
                bind(index, to: .double)
            }
        }
    }

    func unify(_ first: TypeRef, _ second: TypeRef) -> Bool {
        let left = shallow(first)
        let right = shallow(second)
        switch (left, right) {
        case (.variable(let a), .variable(let b)):
            return a == b || unifyVariables(a.index, b.index)
        case (.variable(let variable), let concrete), (let concrete, .variable(let variable)):
            return bindVariable(variable.index, to: concrete)
        case (.array(let a), .array(let b)), (.optional(let a), .optional(let b)), (.stateBox(let a), .stateBox(let b)):
            return unify(a, b)
        case (.sequence(let leftKind, let a), .sequence(let rightKind, let b)) where leftKind == rightKind:
            return unify(a, b)
        case (.function(let leftParameters, let leftResult), .function(let rightParameters, let rightResult)):
            guard leftParameters.count == rightParameters.count else { return false }
            return zip(leftParameters, rightParameters).allSatisfy(unify) && unify(leftResult, rightResult)
        case (.structure(let a), .structure(let b)) where a !== b && keyValuePairs.contains(ObjectIdentifier(a)):
            guard keyValuePairs.contains(ObjectIdentifier(b)), a.fields.count == 2, b.fields.count == 2, pairUnificationDepth < maximumPairUnificationDepth else {
                return false
            }
            pairUnificationDepth += 1
            defer { pairUnificationDepth -= 1 }
            return unify(a.fields[0].type, b.fields[0].type) && unify(a.fields[1].type, b.fields[1].type)
        case (.structure(let a), .structure(let b)) where a !== b:
            guard structuralPairs.contains(ObjectIdentifier(a)), structuralPairs.contains(ObjectIdentifier(b)),
                  a.fields.count == 2, b.fields.count == 2, pairUnificationDepth < maximumPairUnificationDepth else {
                return false
            }
            pairUnificationDepth += 1
            defer { pairUnificationDepth -= 1 }
            return unify(a.fields[1].type, b.fields[1].type)
        default:
            return left == right
        }
    }

    private func unifyVariables(_ first: Int, _ second: Int) -> Bool {
        switch (kinds[first], kinds[second]) {
        case (.general, _), (.integerLiteral, .floatLiteral):
            bind(first, to: .variable(TypeVariable(index: second)))
        default:
            bind(second, to: .variable(TypeVariable(index: first)))
        }
        return true
    }

    func recordNonDefaultLiteral() {
        nonDefaultLiterals += 1
    }

    private func bindVariable(_ index: Int, to concrete: TypeRef) -> Bool {
        switch kinds[index] {
        case .general:
            if occurs(index, in: concrete) { return false }
        case .integerLiteral:
            guard concrete == .int || concrete == .double else { return false }
            if concrete == .double { nonDefaultLiterals += 1 }
        case .floatLiteral:
            guard concrete == .double else { return false }
        }
        bind(index, to: concrete)
        return true
    }

    private func bind(_ index: Int, to type: TypeRef) {
        bindings[index] = type
        trail.append(index)
    }

    private func occurs(_ index: Int, in type: TypeRef) -> Bool {
        switch shallow(type) {
        case .variable(let variable):
            variable.index == index
        case .array(let element), .sequence(_, let element):
            occurs(index, in: element)
        case .optional(let wrapped), .stateBox(let wrapped):
            occurs(index, in: wrapped)
        case .function(let parameters, let result):
            parameters.contains { occurs(index, in: $0) } || occurs(index, in: result)
        case .structure(let structure) where structuralPairs.contains(ObjectIdentifier(structure)) && structure.fields.count == 2:
            occursInPair(index, structure.fields[1].type)
        case .structure(let structure) where keyValuePairs.contains(ObjectIdentifier(structure)) && structure.fields.count == 2:
            occursInPair(index, structure.fields[0].type) || occursInPair(index, structure.fields[1].type)
        default:
            false
        }
    }

    private func occursInPair(_ index: Int, _ element: TypeRef) -> Bool {
        guard occursDepth < maximumPairUnificationDepth else { return true }
        occursDepth += 1
        defer { occursDepth -= 1 }
        return occurs(index, in: element)
    }

    private func describeDictionary(_ pair: TypeRef) -> String {
        guard case .structure(let declaration) = shallow(pair), declaration.fields.count == 2 else { return "Dictionary" }
        return "[\(describe(declaration.fields[0].type)): \(describe(declaration.fields[1].type))]"
    }

    func isInoutMarker(_ type: TypeRef) -> Bool {
        if case .structure(let declaration) = shallow(type) { return declaration === inoutMarker }
        return false
    }

    func runtimeName(_ type: TypeRef) -> String {
        switch shallow(type) {
        case .array(let element): "Array<\(runtimeName(element))>"
        case .optional(let wrapped): "Optional<\(runtimeName(wrapped))>"
        case .sequence(.set, let element): "Set<\(runtimeName(element))>"
        case .sequence(.dictionary, let pair): runtimeDictionaryName(pair)
        case .function(let parameters, let result) where !(parameters.count == 2 && isInoutMarker(parameters[1])):
            "(\(parameters.map(runtimeName).joined(separator: ", "))) -> \(runtimeName(result))"
        case .structure(let declaration) where keyValuePairs.contains(ObjectIdentifier(declaration)) && declaration.fields.count == 2:
            "(key: \(runtimeName(declaration.fields[0].type)), value: \(runtimeName(declaration.fields[1].type)))"
        case .structure(let declaration): declaration.printedName ?? declaration.name
        case .enumeration(let declaration): declaration.printedName ?? declaration.name
        default: describe(type)
        }
    }

    private func runtimeDictionaryName(_ pair: TypeRef) -> String {
        guard case .structure(let declaration) = shallow(pair), declaration.fields.count == 2 else { return "Dictionary" }
        return "Dictionary<\(runtimeName(declaration.fields[0].type)), \(runtimeName(declaration.fields[1].type))>"
    }

    func describe(_ type: TypeRef) -> String {
        switch shallow(type) {
        case .int: "Int"
        case .double: "Double"
        case .bool: "Bool"
        case .string: "String"
        case .uuid: "UUID"
        case .date: "Date"
        case .void: "Void"
        case .view: "some View"
        case .swiftUIValue(let name): name
        case .substring: "Substring"
        case .character: "Character"
        case .sequence(.arraySlice, let element): "ArraySlice<\(describe(element))>"
        case .sequence(.indexSet, _): "IndexSet"
        case .sequence(.set, let element): "Set<\(describe(element))>"
        case .sequence(.dictionary, let pair): describeDictionary(pair)
        case .sequence(.dictionaryKeys, let key): "Dictionary<\(describe(key)), _>.Keys"
        case .sequence(.dictionaryValues, let value): "Dictionary<_, \(describe(value))>.Values"
        case .sequence(.reversed, .character): "ReversedCollection<String>"
        case .sequence(.reversed, let element): "ReversedCollection<[\(describe(element))]>"
        case .range(let closed): closed ? "ClosedRange<Int>" : "Range<Int>"
        case .stateBox(let value): "Binding<\(describe(value))>"
        case .array(let element): "[\(describe(element))]"
        case .optional(let wrapped): "\(describe(wrapped))?"
        case .function(let parameters, _) where parameters.count == 2 && isInoutMarker(parameters[1]):
            "(inout \(describe(parameters[0]))) -> Void"
        case .function(let parameters, let result):
            "(\(parameters.map(describe).joined(separator: ", "))) -> \(describe(result))"
        case .structure(let declaration) where keyValuePairs.contains(ObjectIdentifier(declaration)) && declaration.fields.count == 2:
            "(key: \(describe(declaration.fields[0].type)), value: \(describe(declaration.fields[1].type)))"
        case .structure(let declaration): declaration.name
        case .enumeration(let declaration): declaration.name
        case .variable(let variable):
            switch kinds[variable.index] {
            case .general: "_"
            case .integerLiteral: "integer literal"
            case .floatLiteral: "float literal"
            }
        }
    }
}
