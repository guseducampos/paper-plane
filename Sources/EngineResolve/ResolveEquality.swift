import EngineDiagnostics
import EngineIR

struct EqualityProblem: Error {
    let code: DiagnosticCode
    let item: String
    let alternative: String?
}

extension Resolver {
    func checkEquality(_ comparison: Expr, operatorName: String, at position: Int32) {
        guard case .comparison(_, let lhs, let rhs) = comparison.kind, !solver.isPoisoned(lhs.type) else { return }
        let type = solver.shallow(lhs.type)
        if case .sequence(.set, let element) = type {
            checkSetEquality(comparison, lhs, rhs, element: element, operatorName: operatorName, at: position)
            return
        }
        if case .structure(let structure) = type, let foundationDates,
           [foundationDates.calendar, foundationDates.timeZone, foundationDates.components].contains(where: { $0 === structure }) {
            report(.unsupportedType, at: position, item: "'\(operatorName)' on \(structure.name)", alternative: "compare the parts you need, such as the time zone's identifier")
            return
        }
        if case .sequence(let kind, _) = type, [.dictionaryKeys, .dictionaryValues].contains(kind) {
            report(.unsupportedType, at: position, item: "'\(operatorName)' on \(solver.describe(type))", alternative: "compare the counts and the value for each key")
            return
        }
        if let custom = customOperator(operatorName, on: type) {
            comparison.kind = .call(custom, [lhs, rhs])
            return
        }
        if let problem = equalityProblem(of: type, operatorName: operatorName) {
            report(problem.code, at: position, item: problem.item, alternative: problem.alternative)
        }
    }

    private func checkSetEquality(_ comparison: Expr, _ lhs: Expr, _ rhs: Expr, element: TypeRef, operatorName: String, at position: Int32) {
        var seen: Set<ObjectIdentifier> = []
        guard isReflexive(element, visited: &seen) else {
            report(
                .unsupportedType,
                at: position,
                item: "'\(operatorName)' on \(solver.describe(lhs.type)), whose elements are not always equal to themselves, so Swift's shortcut for sets that share storage would change the result",
                alternative: "compare the elements one by one"
            )
            return
        }
        let equal = setEquality(lhs, rhs, element: element, at: position)
        guard case .comparison(let kind, _, _) = comparison.kind else { return }
        comparison.kind = kind == .notEqual ? .logicalNot(equal) : equal.kind
    }

    func equalityProblem(of type: TypeRef, operatorName: String) -> EqualityProblem? {
        guard !solver.isPoisoned(type) else { return nil }
        do throws(EqualityProblem) {
            try prepareEquality(of: type, operatorName: operatorName)
            return nil
        } catch {
            return error
        }
    }

    private func prepareEquality(of type: TypeRef, operatorName: String) throws(EqualityProblem) {
        var visited: Set<ObjectIdentifier> = []
        try prepareEquality(of: type, operatorName: operatorName, visited: &visited)
    }

    private func prepareEquality(of type: TypeRef, operatorName: String, visited: inout Set<ObjectIdentifier>) throws(EqualityProblem) {
        switch solver.shallow(type) {
        case .int, .double, .bool, .string, .uuid, .substring, .character, .date:
            return
        case .optional(let wrapped):
            try prepareEquality(of: wrapped, operatorName: operatorName, visited: &visited)
        case .array(let element):
            try prepareEquality(of: element, operatorName: operatorName, visited: &visited)
            var seen: Set<ObjectIdentifier> = []
            if !isReflexive(element, visited: &seen) {
                throw EqualityProblem(
                    code: .unsupportedType,
                    item: "'\(operatorName)' on \(solver.describe(.array(element))), whose elements are not always equal to themselves, so Swift's shortcut for arrays that share storage would change the result",
                    alternative: "compare the elements one by one"
                )
            }
        case .enumeration(let enumeration) where !enumeration.hasPayloads:
            return
        case .enumeration(let enumeration):
            try prepareNominalEquality(.enumeration(enumeration), name: enumeration.name, operatorName: operatorName, visited: &visited)
        case .structure(let structure):
            if pairStructureIDs.contains(ObjectIdentifier(structure)) || enumeratedSequenceIDs.contains(ObjectIdentifier(structure))
                || tupleStructureIDs.contains(ObjectIdentifier(structure)) {
                throw EqualityProblem(code: .unsupportedType, item: "'\(operatorName)' on \(structure.name)", alternative: "compare the fields one by one")
            }
            try prepareNominalEquality(.structure(structure), name: structure.name, operatorName: operatorName, visited: &visited)
        case .swiftUIValue("Color"):
            return
        case .swiftUIValue(let name):
            throw EqualityProblem(code: .unsupportedType, item: "comparing \(name) values", alternative: nil)
        case .sequence(.dictionary, _):
            try prepareDictionaryEquality(of: type, operatorName: operatorName, visited: &visited)
        case .sequence(.set, _):
            throw EqualityProblem(
                code: .unsupportedType,
                item: "'\(operatorName)' on \(solver.describe(type)) inside another value",
                alternative: "compare the collections directly with =="
            )
        default:
            throw EqualityProblem(code: .typeMismatch, item: "'\(operatorName)' cannot be applied to \(solver.describe(type))", alternative: nil)
        }
    }

    private func prepareDictionaryEquality(of type: TypeRef, operatorName: String, visited: inout Set<ObjectIdentifier>) throws(EqualityProblem) {
        guard let parts = dictionaryParts(type) else {
            throw EqualityProblem(code: .typeMismatch, item: "'\(operatorName)' cannot be applied to \(solver.describe(type))", alternative: nil)
        }
        try prepareEquality(of: parts.key, operatorName: operatorName, visited: &visited)
        try prepareEquality(of: parts.value, operatorName: operatorName, visited: &visited)
        var seen: Set<ObjectIdentifier> = []
        if !isReflexive(parts.key, visited: &seen) || !isReflexive(parts.value, visited: &seen) {
            throw EqualityProblem(
                code: .unsupportedType,
                item: "'\(operatorName)' on \(solver.describe(type)), whose keys or values are not always equal to themselves, so Swift's shortcut for dictionaries that share storage would change the result",
                alternative: "compare the values one by one"
            )
        }
        if parts.pair.equality == nil {
            parts.pair.equality = synthesizedDictionaryEquality(of: type, pair: parts.pair)
        }
    }

    private func synthesizedDictionaryEquality(of type: TypeRef, pair: StructDecl) -> FunctionDecl {
        let function = FunctionDecl(name: "==", position: 0)
        function.parent = main
        let lhs = Variable(name: "lhs", isMutable: false, type: type, owner: function)
        let rhs = Variable(name: "rhs", isMutable: false, type: type, owner: function)
        function.parameters = [Parameter(label: nil, variable: lhs, defaultValue: nil), Parameter(label: nil, variable: rhs, defaultValue: nil)]
        function.result = .bool
        let outerFunction = currentFunction
        currentFunction = function
        defer { currentFunction = outerFunction }
        let at: Int32 = 0
        let locals = LoopLocals(resolver: self, at: at)
        let pairType = TypeRef.structure(pair)
        let left = asArray(locals.read(lhs), element: pairType)
        let right = asArray(locals.read(rhs), element: pairType)
        let entry = locals.variable("$entry", pairType, mutable: false)
        let found = locals.variable("$found", .int, mutable: false)
        let keyType = pair.fields[0].type
        let valueType = pair.fields[1].type
        let falseValue = Expr(.boolLiteral(false), type: .bool, position: at)
        let count = { (array: Expr) in Expr(.builtin(.arrayCount, [array]), type: .int, position: at) }
        let countsDiffer = Expr(.comparison(.notEqual, count(left), count(right)), type: .bool, position: at)
        let missing = Expr(.comparison(.less, locals.read(found), locals.integer(0)), type: .bool, position: at)
        let otherValue = Expr(.field(Expr(.subscriptGet(right, locals.read(found)), type: pairType, position: at), 1), type: valueType, position: at)
        let ownValue = Expr(.field(locals.read(entry), 1), type: valueType, position: at)
        let valuesEqual = Expr(.comparison(.equal, otherValue, ownValue), type: .bool, position: at)
        let key = Expr(.field(locals.read(entry), 0), type: keyType, position: at)
        function.body = [
            .ifElse([.boolean(countsDiffer)], then: [.returnValue(falseValue, position: at)], otherwise: []),
            .forArray(entry, array: left, body: [
                .declare(found, hashedIndex(in: right, element: pairType, of: key, keyed: true, at: at)),
                .ifElse([.boolean(missing)], then: [.returnValue(falseValue, position: at)], otherwise: []),
                .ifElse([.boolean(Expr(.logicalNot(valuesEqual), type: .bool, position: at))], then: [.returnValue(falseValue, position: at)], otherwise: []),
            ], target: JumpTarget()),
            .returnValue(Expr(.boolLiteral(true), type: .bool, position: at), position: at),
        ]
        synthesizedEqualities.append(function)
        return function
    }

    private func prepareNominalEquality(_ type: TypeRef, name: String, operatorName: String, visited: inout Set<ObjectIdentifier>) throws(EqualityProblem) {
        guard let identifier = nominalIdentity(type), visited.insert(identifier).inserted else { return }
        guard equatableDeclarations[identifier] != nil else {
            throw EqualityProblem(
                code: .typeMismatch,
                item: "'\(operatorName)' cannot be applied to \(name), which does not declare Equatable",
                alternative: "declare Equatable, as in \(nominalKeyword(type)) \(name): Equatable"
            )
        }
        if let custom = customOperator("==", on: type) {
            setEquality(custom, of: type)
            return
        }
        for member in storedMemberTypes(of: type) {
            try prepareEquality(of: member, operatorName: operatorName, visited: &visited)
        }
        if equalityFunction(of: type) == nil {
            setEquality(synthesizedEquality(of: type), of: type)
        }
    }

    private func nominalKeyword(_ type: TypeRef) -> String {
        if case .enumeration = type { return "enum" }
        return "struct"
    }

    private func storedMemberTypes(of type: TypeRef) -> [TypeRef] {
        switch type {
        case .structure(let structure): structure.fields.map(\.type)
        case .enumeration(let enumeration): enumeration.cases.flatMap { $0.payload.map(\.type) }
        default: []
        }
    }

    private func equalityFunction(of type: TypeRef) -> FunctionDecl? {
        switch type {
        case .structure(let structure): structure.equality
        case .enumeration(let enumeration): enumeration.equality
        default: nil
        }
    }

    private func setEquality(_ function: FunctionDecl, of type: TypeRef) {
        switch type {
        case .structure(let structure): structure.equality = function
        case .enumeration(let enumeration): enumeration.equality = function
        default: break
        }
    }

    private func isReflexive(_ type: TypeRef, visited: inout Set<ObjectIdentifier>) -> Bool {
        switch solver.shallow(type) {
        case .int, .bool, .string, .uuid, .substring, .character, .swiftUIValue("Color"):
            return true
        case .optional(let wrapped), .array(let wrapped):
            return isReflexive(wrapped, visited: &visited)
        case .sequence(.dictionary, _):
            guard let parts = dictionaryParts(type) else { return false }
            return isReflexive(parts.key, visited: &visited) && isReflexive(parts.value, visited: &visited)
        case .enumeration(let enumeration) where !enumeration.hasPayloads:
            return true
        case .structure(let structure):
            guard customOperator("==", on: .structure(structure)) == nil else { return false }
            guard visited.insert(ObjectIdentifier(structure)).inserted else { return true }
            return structure.fields.allSatisfy { isReflexive($0.type, visited: &visited) }
        case .enumeration(let enumeration):
            guard customOperator("==", on: .enumeration(enumeration)) == nil else { return false }
            guard visited.insert(ObjectIdentifier(enumeration)).inserted else { return true }
            return enumeration.cases.allSatisfy { $0.payload.allSatisfy { isReflexive($0.type, visited: &visited) } }
        default:
            return false
        }
    }

    func customOperator(_ name: String, on type: TypeRef) -> FunctionDecl? {
        guard let candidates = membersTable(of: type)?.staticMethods[name] else { return nil }
        let found = candidates.first { function in
            !function.isThrowing && !function.isAsync && function.parameters.count == 2 && function.parameters.allSatisfy { solver.shallow($0.variable.type) == type }
                && solver.shallow(function.result) == .bool
        }
        guard let found, !isVisibleMember(found) else { return found }
        return isReachedThroughAConformance(name, on: type) ? found : nil
    }

    private func synthesizedEquality(of type: TypeRef) -> FunctionDecl {
        let position = nominalIdentity(type).flatMap { equatableDeclarations[$0]?.position } ?? 0
        let function = FunctionDecl(name: "==", position: position)
        let lhs = Variable(name: "lhs", isMutable: false, type: type, owner: function)
        let rhs = Variable(name: "rhs", isMutable: false, type: type, owner: function)
        function.parameters = [Parameter(label: nil, variable: lhs, defaultValue: nil), Parameter(label: nil, variable: rhs, defaultValue: nil)]
        function.result = .bool
        let builder = EqualityBuilder(function: function, position: position)
        switch type {
        case .structure(let structure):
            function.body = [builder.returning(builder.fieldsEqual(structure, builder.read(lhs), builder.read(rhs)))]
        case .enumeration(let enumeration):
            function.body = builder.casesEqual(enumeration, builder.read(lhs), builder.read(rhs))
        default:
            break
        }
        synthesizedEqualities.append(function)
        return function
    }
}

private struct EqualityBuilder {
    let function: FunctionDecl
    let position: Int32

    func read(_ variable: Variable) -> Expr {
        Expr(.variable(variable), type: variable.type, position: position)
    }

    func returning(_ value: Expr) -> Stmt {
        .returnValue(value, position: position)
    }

    func literal(_ value: Bool) -> Expr {
        Expr(.boolLiteral(value), type: .bool, position: position)
    }

    func allEqual(_ pairs: [(Expr, Expr)]) -> Expr {
        let comparisons = pairs.map { left, right in
            Expr(.comparison(.equal, left, right), type: .bool, position: position)
        }
        guard var combined = comparisons.last else { return literal(true) }
        for comparison in comparisons.dropLast().reversed() {
            combined = Expr(.logicalAnd(comparison, combined), type: .bool, position: position)
        }
        return combined
    }

    func fieldsEqual(_ structure: StructDecl, _ left: Expr, _ right: Expr) -> Expr {
        allEqual(structure.fields.indices.map { index in
            let type = structure.fields[index].type
            return (
                Expr(.field(left, index), type: type, position: position),
                Expr(.field(right, index), type: type, position: position)
            )
        })
    }

    func casesEqual(_ enumeration: EnumDecl, _ left: Expr, _ right: Expr) -> [Stmt] {
        let cases = enumeration.cases.map { enumCase -> SwitchCase in
            let leftValues = enumCase.payload.map { Variable(name: "l", isMutable: false, type: $0.type, owner: function) }
            let rightValues = enumCase.payload.map { Variable(name: "r", isMutable: false, type: $0.type, owner: function) }
            let matchesRight = Condition.pattern(.enumCase(enumCase.index, rightValues.map(Pattern.binding)), right)
            let payloadsEqual = allEqual(zip(leftValues, rightValues).map { (read($0), read($1)) })
            return SwitchCase(
                patterns: [.enumCase(enumCase.index, leftValues.map(Pattern.binding))],
                guardCondition: nil,
                body: [.ifElse([matchesRight], then: [returning(payloadsEqual)], otherwise: [returning(literal(false))])]
            )
        }
        return [.switchOver(left, cases, target: JumpTarget())]
    }
}
