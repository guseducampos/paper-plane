import EngineDiagnostics
import EngineIR
import SwiftSyntax

private let setSequenceMethods: Set<String> = [
    "map", "compactMap", "flatMap", "forEach", "reduce", "allSatisfy", "first", "min", "max", "sorted", "joined", "count",
    "randomElement", "shuffled", "enumerated",
]
private let setAlgebraMethods: Set<String> = ["union", "intersection", "subtracting", "symmetricDifference"]
private let setFormingMethods: [String: String] = [
    "formUnion": "union", "formIntersection": "intersection", "subtract": "subtracting", "formSymmetricDifference": "symmetricDifference",
]
private let setInitializerAlternative = "write Set<Int>(), Set(array) or a literal with a written type, as in let tags: Set<String> = [\"a\"]"
let setMemberAlternative = "use count, isEmpty, contains, insert, remove, removeAll, union, intersection, subtracting, symmetricDifference, isSubset(of:), filter, map, sorted, or loop over it"

extension Resolver {
    func setInitializer(_ callArguments: CallArguments, element explicit: TypeRef?, expected: TypeRef?, at: Int32) throws -> Expr {
        var element = explicit ?? solver.fresh()
        if explicit == nil, let expected, case .sequence(.set, let expectedElement) = solver.shallow(expected) {
            element = expectedElement
        }
        requireHashableKey(element, owner: "Set element", at: at)
        deferredChecks.append(.inferred(setType(of: element), item: "Set", position: at))
        guard let argument = callArguments.items.first else {
            return retyped(Expr(.arrayLiteral([]), type: .array(element), position: at), as: setType(of: element))
        }
        guard callArguments.items.count == 1, argument.label == nil else {
            throw failure(.unsupportedMember, at: at, item: "Set(\(labelList(callArguments)))", alternative: setInitializerAlternative)
        }
        let source = try sequenceArgument(argument, element: element, name: "Set")
        return uniqueElements(of: source, element: element, at: at)
    }

    func setLiteral(_ literal: Expr, element: TypeRef, at: Int32) -> Expr {
        requireHashableKey(element, owner: "Set element", at: at)
        return uniqueElements(of: literal, element: element, at: at)
    }

    func setMember(_ name: String, base: Expr, element: TypeRef, at: Int32) throws -> Expr {
        switch name {
        case "count", "isEmpty", "first":
            return try valueMember(name, base: asArray(base, element: element), at: at)
        default:
            throw failure(.unsupportedMember, at: at, item: "Set.\(name)", alternative: setMemberAlternative)
        }
    }

    func setMethod(_ name: String, base: Expr, element: TypeRef, _ callArguments: CallArguments, at: Int32) throws -> Expr {
        let elements = asArray(base, element: element)
        switch name {
        case "contains" where !isPredicateCall(callArguments):
            let value = try singleValue(callArguments, element: element, name: name, at: at)
            return isPresent(hashedIndex(in: elements, element: element, of: value, keyed: false, at: at), at: at)
        case "contains":
            return try predicateLoop(.contains, base: elements, element: element, callArguments, at: at)
        case "insert":
            return try setInsert(base: base, element: element, callArguments, at: at)
        case "remove":
            return try setRemove(base: base, element: element, callArguments, at: at)
        case "removeAll" where callArguments.items.isEmpty:
            try requireMutable(base, at: at, item: "removeAll on an immutable set")
            return Expr(.builtin(.arrayRemoveAll, [elements]), type: .void, position: at)
        case "filter":
            let filtered = try predicateLoop(.filter, base: elements, element: element, callArguments, at: at)
            return Expr(filtered.kind, type: setType(of: element), position: at)
        case _ where setAlgebraMethods.contains(name):
            let other = try singleSequence(callArguments, element: element, name: name, at: at)
            return setAlgebra(name, elements, other, element: element, at: at)
        case _ where setFormingMethods[name] != nil:
            try requireMutable(base, at: at, item: "\(name) on an immutable set")
            try requireStablePlace(base, item: name, at: at, writesOnce: true)
            let other = try singleSequence(callArguments, element: element, name: name, at: at)
            let combined = setAlgebra(setFormingMethods[name] ?? "union", elements, other, element: element, argumentFirst: true, at: at)
            let locals = LoopLocals(resolver: self, at: at)
            let done = locals.variable("", .void)
            return locals.value([.assign(target: base, value: combined, position: at)], result: done)
        case "isSubset", "isSuperset", "isDisjoint":
            let label = name == "isDisjoint" ? "with" : "of"
            guard callArguments.items.count == 1, callArguments.items[0].label == label else {
                throw failure(.wrongArguments, at: at, item: "\(name) takes one sequence labeled \(label):")
            }
            let other = try sequenceArgument(callArguments.items[0], element: element, name: name)
            switch name {
            case "isSubset": return everyElement(of: elements, isIn: other, element: element, expected: true, at: at)
            case "isSuperset": return everyElement(of: other, isIn: elements, element: element, expected: true, at: at)
            default: return everyElement(of: elements, isIn: other, element: element, expected: false, at: at)
            }
        case _ where setSequenceMethods.contains(name):
            return try arrayMethod(name, base: elements, element: element, callArguments, at: at)
        default:
            throw failure(.unsupportedMember, at: at, item: "Set.\(name)", alternative: setMemberAlternative)
        }
    }

    private func singleValue(_ callArguments: CallArguments, element: TypeRef, name: String, at: Int32) throws -> Expr {
        guard callArguments.items.count == 1, let argument = callArguments.items.first, argument.label == nil else {
            throw failure(.wrongArguments, at: at, item: "\(name) takes one unlabeled argument")
        }
        return try coerce(try expression(argument.value, expected: element), to: element, syntax: argument.value)
    }

    private func singleSequence(_ callArguments: CallArguments, element: TypeRef, name: String, at: Int32) throws -> Expr {
        guard callArguments.items.count == 1, let argument = callArguments.items.first, argument.label == nil else {
            throw failure(.wrongArguments, at: at, item: "\(name) takes one sequence")
        }
        return try sequenceArgument(argument, element: element, name: name)
    }

    private func setInsert(base: Expr, element: TypeRef, _ callArguments: CallArguments, at: Int32) throws -> Expr {
        try requireMutable(base, at: at, item: "insert on an immutable set")
        try requireStablePlace(base, item: "insert", at: at)
        let value = try singleValue(callArguments, element: element, name: "insert", at: at)
        let resultType = tupleResult(named: "(inserted: Bool, memberAfterInsert: \(solver.describe(element)))", fields: [("inserted", .bool), ("memberAfterInsert", element)])
        let locals = LoopLocals(resolver: self, at: at)
        let newValue = locals.variable("$value", element, mutable: false)
        let found = locals.variable("$found", .int, mutable: false)
        let inserted = locals.variable("$inserted", .bool, mutable: false)
        let result = locals.variable("", .structure(resultType))
        let elements = asArray(base, element: element)
        let append = Expr(.builtin(.arrayAppend, [elements, locals.read(newValue)]), type: .void, position: at)
        let existing = Expr(.subscriptGet(asArray(base, element: element), locals.read(found)), type: element, position: at)
        let member = Expr(.ternary(locals.read(inserted), locals.read(newValue), existing), type: element, position: at)
        return locals.value([
            .declare(newValue, value),
            .declare(found, hashedIndex(in: asArray(base, element: element), element: element, of: locals.read(newValue), keyed: false, at: at)),
            .declare(inserted, isAbsent(locals.read(found), at: at)),
            .ifElse([.boolean(locals.read(inserted))], then: [.expression(append)], otherwise: []),
            locals.assign(result, Expr(.structInit(resultType, [locals.read(inserted), member]), type: .structure(resultType), position: at)),
        ], result: result)
    }

    private func setRemove(base: Expr, element: TypeRef, _ callArguments: CallArguments, at: Int32) throws -> Expr {
        try requireMutable(base, at: at, item: "remove on an immutable set")
        try requireStablePlace(base, item: "remove", at: at)
        let value = try singleValue(callArguments, element: element, name: "remove", at: at)
        let locals = LoopLocals(resolver: self, at: at)
        let needle = locals.variable("$value", element, mutable: false)
        let found = locals.variable("$found", .int, mutable: false)
        let result = locals.variable("", .optional(element))
        let removed = Expr(.builtin(.arrayRemoveAt, [asArray(base, element: element), locals.read(found)]), type: element, position: at)
        return locals.value([
            .declare(needle, value),
            .declare(found, hashedIndex(in: asArray(base, element: element), element: element, of: locals.read(needle), keyed: false, at: at)),
            locals.assign(result, Expr(.nilLiteral, type: .optional(element), position: at)),
            .ifElse([.boolean(isPresent(locals.read(found), at: at))], then: [locals.assign(result, Expr(.optionalWrap(removed), type: .optional(element), position: at))], otherwise: []),
        ], result: result)
    }

    private func setAlgebra(_ name: String, _ elements: Expr, _ other: Expr, element: TypeRef, argumentFirst: Bool = false, at: Int32) -> Expr {
        let locals = LoopLocals(resolver: self, at: at)
        let receiver = locals.variable("$receiver", .array(element), mutable: false)
        let argument = locals.variable("$other", .array(element), mutable: false)
        let result = locals.variable("", .array(element))
        let item = locals.variable("$item", element, mutable: false)
        let appendItem = Stmt.expression(Expr(.builtin(.arrayAppend, [locals.read(result), locals.read(item)]), type: .void, position: at))
        func index(in array: Variable) -> Expr {
            hashedIndex(in: locals.read(array), element: element, of: locals.read(item), keyed: false, at: at)
        }
        let receiverDeclaration = Stmt.declare(receiver, elements)
        let argumentDeclaration = Stmt.declare(argument, other)
        var statements = argumentFirst ? [argumentDeclaration, receiverDeclaration] : [receiverDeclaration, argumentDeclaration]
        switch name {
        case "union":
            statements.append(locals.assign(result, locals.read(receiver)))
            statements.append(.forArray(item, array: locals.read(argument), body: [
                .ifElse([.boolean(isAbsent(index(in: result), at: at))], then: [appendItem], otherwise: []),
            ], target: JumpTarget()))
        case "intersection":
            statements.append(locals.assign(result, Expr(.arrayLiteral([]), type: .array(element), position: at)))
            statements.append(.forArray(item, array: locals.read(receiver), body: [
                .ifElse([.boolean(isPresent(index(in: argument), at: at))], then: [appendItem], otherwise: []),
            ], target: JumpTarget()))
        case "subtracting":
            statements.append(locals.assign(result, Expr(.arrayLiteral([]), type: .array(element), position: at)))
            statements.append(.forArray(item, array: locals.read(receiver), body: [
                .ifElse([.boolean(isAbsent(index(in: argument), at: at))], then: [appendItem], otherwise: []),
            ], target: JumpTarget()))
        default:
            let second = locals.variable("$item", element, mutable: false)
            let appendSecond = Stmt.expression(Expr(.builtin(.arrayAppend, [locals.read(result), locals.read(second)]), type: .void, position: at))
            let secondInReceiver = hashedIndex(in: locals.read(receiver), element: element, of: locals.read(second), keyed: false, at: at)
            let secondInResult = hashedIndex(in: locals.read(result), element: element, of: locals.read(second), keyed: false, at: at)
            let isNew = Expr(.logicalAnd(isAbsent(secondInReceiver, at: at), isAbsent(secondInResult, at: at)), type: .bool, position: at)
            statements.append(locals.assign(result, Expr(.arrayLiteral([]), type: .array(element), position: at)))
            statements.append(.forArray(item, array: locals.read(receiver), body: [
                .ifElse([.boolean(isAbsent(index(in: argument), at: at))], then: [appendItem], otherwise: []),
            ], target: JumpTarget()))
            statements.append(.forArray(second, array: locals.read(argument), body: [
                .ifElse([.boolean(isNew)], then: [appendSecond], otherwise: []),
            ], target: JumpTarget()))
        }
        let value = locals.value(statements, result: result)
        return Expr(value.kind, type: setType(of: element), position: at)
    }

    private func everyElement(of elements: Expr, isIn other: Expr, element: TypeRef, expected: Bool, at: Int32) -> Expr {
        let locals = LoopLocals(resolver: self, at: at)
        let source = locals.variable("$elements", .array(element), mutable: false)
        let container = locals.variable("$other", .array(element), mutable: false)
        let item = locals.variable("$item", element, mutable: false)
        let result = locals.variable("", .bool)
        let loop = JumpTarget()
        let found = hashedIndex(in: locals.read(container), element: element, of: locals.read(item), keyed: false, at: at)
        let breaks = expected ? isAbsent(found, at: at) : isPresent(found, at: at)
        return locals.value([
            .declare(source, elements),
            .declare(container, other),
            locals.assign(result, boolConstant(true, at: at)),
            .forArray(item, array: locals.read(source), body: [
                .ifElse([.boolean(breaks)], then: [locals.assign(result, boolConstant(false, at: at)), .breakTo(loop)], otherwise: []),
            ], target: loop),
        ], result: result)
    }

    func setEquality(_ left: Expr, _ right: Expr, element: TypeRef, at: Int32) -> Expr {
        let locals = LoopLocals(resolver: self, at: at)
        let lhs = locals.variable("$lhs", .array(element), mutable: false)
        let rhs = locals.variable("$rhs", .array(element), mutable: false)
        let result = locals.variable("", .bool)
        let leftCount = Expr(.builtin(.arrayCount, [locals.read(lhs)]), type: .int, position: at)
        let rightCount = Expr(.builtin(.arrayCount, [locals.read(rhs)]), type: .int, position: at)
        let sameCount = Expr(.comparison(.equal, leftCount, rightCount), type: .bool, position: at)
        let contained = everyElement(of: locals.read(lhs), isIn: locals.read(rhs), element: element, expected: true, at: at)
        return locals.value([
            .declare(lhs, asArray(left, element: element)),
            .declare(rhs, asArray(right, element: element)),
            locals.assign(result, Expr(.logicalAnd(sameCount, contained), type: .bool, position: at)),
        ], result: result)
    }
}
