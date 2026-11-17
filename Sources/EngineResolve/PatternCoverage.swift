import EngineIR

let exhaustivenessBudget = 400_000

struct PatternConstructor {
    enum Kind: Equatable {
        case enumCase(Int)
        case some
        case none
        case boolean(Bool)
    }

    let kind: Kind
    let name: String
    let fields: [TypeRef]
}

extension Resolver {
    func patternConstructors(of type: TypeRef) -> [PatternConstructor]? {
        switch solver.shallow(type) {
        case .enumeration(let declaration):
            return declaration.cases.map { PatternConstructor(kind: .enumCase($0.index), name: $0.name, fields: $0.payload.map(\.type)) }
        case .optional(let wrapped):
            return [PatternConstructor(kind: .some, name: "some", fields: [wrapped]), PatternConstructor(kind: .none, name: "nil", fields: [])]
        case .bool:
            return [PatternConstructor(kind: .boolean(true), name: "true", fields: []), PatternConstructor(kind: .boolean(false), name: "false", fields: [])]
        default:
            return nil
        }
    }

    func covers(_ rows: [[Pattern]], _ types: [TypeRef], budget: inout Int) -> Bool {
        budget -= max(1, rows.count * max(1, types.count))
        guard budget > 0 else { return false }
        guard let first = types.first else { return !rows.isEmpty }
        if rows.contains(where: { $0.allSatisfy(isIrrefutablePattern) }) { return true }
        let rest = Array(types.dropFirst())
        guard let constructors = patternConstructors(of: first) else {
            let remaining = rows.filter { isIrrefutablePattern($0[0]) }.map { Array($0.dropFirst()) }
            return covers(remaining, rest, budget: &budget)
        }
        for constructor in constructors where !covers(specialize(rows, by: constructor), constructor.fields + rest, budget: &budget) {
            return false
        }
        return true
    }

    func specialize(_ rows: [[Pattern]], by constructor: PatternConstructor) -> [[Pattern]] {
        rows.compactMap { row in
            guard let head = row.first else { return nil }
            let tail = Array(row.dropFirst())
            if isIrrefutablePattern(head) {
                return Array(repeating: Pattern.wildcard, count: constructor.fields.count) + tail
            }
            switch (head, constructor.kind) {
            case (.enumCase(let index, let payload), .enumCase(let expected)) where index == expected:
                return payload + tail
            case (.optionalSome(let wrapped), .some):
                return [wrapped] + tail
            case (.optionalNone, .none):
                return tail
            case (.value(let value), .boolean(let expected)):
                if case .boolLiteral(let flag) = value.kind, flag == expected { return tail }
                return nil
            default:
                return nil
            }
        }
    }

    private func isIrrefutablePattern(_ pattern: Pattern) -> Bool {
        switch pattern {
        case .wildcard, .binding: true
        default: false
        }
    }
}
