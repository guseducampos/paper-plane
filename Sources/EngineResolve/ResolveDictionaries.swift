import EngineDiagnostics
import EngineIR
import SwiftSyntax

private let pairSequenceMethods: Set<String> = [
    "map", "compactMap", "flatMap", "forEach", "reduce", "allSatisfy", "contains", "first", "min", "max", "sorted", "count",
    "randomElement", "shuffled",
]
private let viewSequenceMethods: Set<String> = [
    "map", "compactMap", "flatMap", "forEach", "reduce", "allSatisfy", "first", "min", "max", "sorted", "joined", "count", "filter",
    "randomElement", "shuffled",
]
let mutatingMethodNames: Set<String> = [
    "append", "insert", "remove", "removeAll", "removeLast", "removeFirst", "sort", "shuffle", "swapAt", "toggle",
    "formUnion", "formIntersection", "subtract", "formSymmetricDifference", "removeValue", "updateValue",
]
private let dictionaryInitializerAlternative = "write [String: Int](), a literal with a written type, as in let ages: [String: Int] = [:], or Dictionary(grouping: items, by: \\.category)"
let dictionaryMemberAlternative = "use count, isEmpty, keys, values, a subscript, removeValue(forKey:), updateValue(_:forKey:), removeAll(), filter, mapValues, compactMapValues, sorted(by:), map, or loop over it"

struct DictionaryRead {
    let read: Expr
    let base: Expr
    let key: Expr
    let defaultValue: Expr?
    let keyType: TypeRef
    let valueType: TypeRef
    let pair: StructDecl
}

extension Resolver {
    func dictionaryTypeSyntax(_ node: DictionaryTypeSyntax) throws -> TypeRef {
        let key = try resolveType(node.key)
        let value = try resolveType(node.value)
        requireHashableKey(key, owner: "Dictionary key", at: position(of: node.key))
        return dictionaryType(key: key, value: value)
    }

    func dictionaryLiteral(_ node: DictionaryExprSyntax, expected: TypeRef?) throws -> Expr {
        let at = position(of: node)
        var contextual = expected
        while let current = contextual, case .optional(let wrapped) = solver.shallow(current) {
            contextual = wrapped
        }
        let parts = contextual.flatMap { dictionaryParts($0) }
        let key = parts?.key ?? solver.fresh()
        let value = parts?.value ?? solver.fresh()
        let pair = keyValuePair(key: key, value: value)
        requireHashableKey(key, owner: "Dictionary key", at: at)
        let type = dictionaryType(key: key, value: value)
        deferredChecks.append(.inferred(type, item: "dictionary literal", position: at))
        guard case .elements(let elements) = node.content else {
            return retyped(Expr(.arrayLiteral([]), type: .array(.structure(pair)), position: at), as: type)
        }
        var pairs: [Expr] = []
        for element in elements {
            let keyValue = try coerce(try expression(element.key, expected: solver.isUnresolved(key) ? nil : key), to: key, syntax: element.key)
            let valueValue = try coerce(try expression(element.value, expected: solver.isUnresolved(value) ? nil : value), to: value, syntax: element.value)
            pairs.append(Expr(.structInit(pair, [keyValue, valueValue]), type: .structure(pair), position: position(of: element)))
        }
        let literal = Expr(.arrayLiteral(pairs), type: .array(.structure(pair)), position: at)
        return uniqueKeys(of: literal, pair: pair, keyType: key, type: type, at: at)
    }

    private func uniqueKeys(of pairs: Expr, pair: StructDecl, keyType: TypeRef, type: TypeRef, at: Int32) -> Expr {
        let locals = LoopLocals(resolver: self, at: at)
        let pairType = TypeRef.structure(pair)
        let source = locals.variable("$pairs", .array(pairType), mutable: false)
        let result = locals.variable("", .array(pairType))
        let item = locals.variable("$pair", pairType, mutable: false)
        let itemKey = Expr(.field(locals.read(item), 0), type: keyType, position: at)
        let seen = hashedIndex(in: locals.read(result), element: pairType, of: itemKey, keyed: true, at: at)
        let trap = Stmt.expression(library(.trapDuplicateKeys, [], .void, at: at))
        let append = Stmt.expression(Expr(.builtin(.arrayAppend, [locals.read(result), locals.read(item)]), type: .void, position: at))
        let value = locals.value([
            .declare(source, pairs),
            locals.assign(result, Expr(.arrayLiteral([]), type: .array(pairType), position: at)),
            .forArray(item, array: locals.read(source), body: [.ifElse([.boolean(isPresent(seen, at: at))], then: [trap], otherwise: [append])], target: JumpTarget()),
        ], result: result)
        return Expr(value.kind, type: type, position: at)
    }

    func emptyDictionaryCall(_ node: DictionaryExprSyntax, _ callArguments: CallArguments, at: Int32) throws -> Expr {
        guard callArguments.items.isEmpty, case .elements(let elements) = node.content, elements.count == 1, let element = elements.first,
              let keyName = element.key.as(DeclReferenceExprSyntax.self), let valueName = element.value.as(DeclReferenceExprSyntax.self) else {
            throw failure(.unsupportedSyntax, at: at, item: "dictionary construction \(text(of: node))", alternative: dictionaryInitializerAlternative)
        }
        let key = try resolveType(TypeSyntax(IdentifierTypeSyntax(name: keyName.baseName)))
        let value = try resolveType(TypeSyntax(IdentifierTypeSyntax(name: valueName.baseName)))
        return try dictionaryInitializer(callArguments, explicit: (key, value), expected: nil, at: at)
    }

    func dictionaryInitializer(_ callArguments: CallArguments, explicit: (key: TypeRef, value: TypeRef)?, expected: TypeRef?, at: Int32) throws -> Expr {
        let expectedParts = expected.flatMap { dictionaryParts($0) }
        let key = explicit?.key ?? expectedParts?.key ?? solver.fresh()
        let value = explicit?.value ?? expectedParts?.value ?? solver.fresh()
        requireHashableKey(key, owner: "Dictionary key", at: at)
        let type = dictionaryType(key: key, value: value)
        deferredChecks.append(.inferred(type, item: "Dictionary", position: at))
        let labels = callArguments.items.map(\.label)
        if labels.isEmpty {
            let pair = keyValuePair(key: key, value: value)
            return retyped(Expr(.arrayLiteral([]), type: .array(.structure(pair)), position: at), as: type)
        }
        if labels == ["grouping", "by"] || (labels == ["grouping", nil] && callArguments.items[1].isTrailingClosure) {
            return try groupedDictionary(callArguments, key: key, value: value, at: at)
        }
        if labels == ["uniqueKeysWithValues"] {
            throw failure(.unsupportedMember, at: at, item: "Dictionary(uniqueKeysWithValues:), which needs tuples the engine does not have", alternative: "start from [:] and set each key in a loop")
        }
        throw failure(.unsupportedMember, at: at, item: "Dictionary(\(labelList(callArguments)))", alternative: dictionaryInitializerAlternative)
    }

    private func groupedDictionary(_ callArguments: CallArguments, key: TypeRef, value: TypeRef, at: Int32) throws -> Expr {
        let sourceSyntax = callArguments.items[0]
        let values = try expression(sourceSyntax.value)
        if solver.isPoisoned(values.type) { throw ResolveAbort() }
        guard let source = iterableArray(enumeratedPairs(values)?.pairs ?? values) else {
            throw failure(.typeMismatch, at: position(of: sourceSyntax.value), item: "Dictionary(grouping:) over \(solver.describe(values.type))", alternative: "group an array")
        }
        guard solver.unify(value, .array(source.element)) else {
            throw failure(.typeMismatch, at: at, item: "Dictionary(grouping:) gives [\(solver.describe(key)): [\(solver.describe(source.element))]]")
        }
        let keyFunction = try closureArgument(CallArguments(items: [callArguments.items[1]]), label: "by", type: .function(parameters: [source.element], result: key), name: "Dictionary(grouping:by:)", at: at)
        let pair = keyValuePair(key: key, value: value)
        let pairType = TypeRef.structure(pair)
        let locals = LoopLocals(resolver: self, at: at)
        let callee = locals.variable("$by", keyFunction.type, mutable: false)
        let item = locals.variable("$item", source.element, mutable: false)
        let itemKey = locals.variable("$key", key, mutable: false)
        let found = locals.variable("$found", .int, mutable: false)
        let result = locals.variable("", .array(pairType))
        let entry = Expr(.structInit(pair, [locals.read(itemKey), Expr(.arrayLiteral([locals.read(item)]), type: .array(source.element), position: at)]), type: pairType, position: at)
        let group = Expr(.field(Expr(.subscriptGet(locals.read(result), locals.read(found)), type: pairType, position: at), 1), type: .array(source.element), position: at)
        let body: [Stmt] = [
            .declare(itemKey, locals.call(callee, [locals.read(item)], result: key)),
            .declare(found, hashedIndex(in: locals.read(result), element: pairType, of: locals.read(itemKey), keyed: true, at: at)),
            .ifElse(
                [.boolean(isAbsent(locals.read(found), at: at))],
                then: [.expression(Expr(.builtin(.arrayAppend, [locals.read(result), entry]), type: .void, position: at))],
                otherwise: [.expression(Expr(.builtin(.arrayAppend, [group, locals.read(item)]), type: .void, position: at))]
            ),
        ]
        let value = locals.value([
            .declare(callee, keyFunction),
            locals.assign(result, Expr(.arrayLiteral([]), type: .array(pairType), position: at)),
            .forArray(item, array: source.array, body: body, target: JumpTarget()),
        ], result: result)
        return Expr(value.kind, type: .sequence(.dictionary, pairType), position: at)
    }

    func dictionarySubscript(_ node: SubscriptCallExprSyntax, base: Expr, at: Int32) throws -> Expr {
        guard let parts = dictionaryParts(base.type) else { throw ResolveAbort() }
        let arguments = Array(node.arguments)
        guard let first = arguments.first, first.label == nil, arguments.count <= 2 else {
            throw failure(.unsupportedMember, at: at, item: "subscript arguments \(text(of: node.arguments))", alternative: "write dict[key] or dict[key, default: value]")
        }
        let key = try coerce(try expression(first.expression, expected: parts.key), to: parts.key, syntax: first.expression)
        var defaultValue: Expr?
        if arguments.count == 2 {
            guard arguments[1].label?.text == "default" else {
                throw failure(.unsupportedMember, at: at, item: "subscript label \(arguments[1].label?.text ?? "_")", alternative: "write dict[key, default: value]")
            }
            defaultValue = try coerce(try expression(arguments[1].expression, expected: parts.value), to: parts.value, syntax: arguments[1].expression)
        }
        let read = dictionaryReadValue(base: base, key: key, defaultValue: defaultValue, parts: parts, at: at)
        dictionaryReads[ObjectIdentifier(read)] = DictionaryRead(read: read, base: base, key: key, defaultValue: defaultValue, keyType: parts.key, valueType: parts.value, pair: parts.pair)
        return read
    }

    private func dictionaryReadValue(base: Expr, key: Expr, defaultValue: Expr?, parts: (key: TypeRef, value: TypeRef, pair: StructDecl), at: Int32) -> Expr {
        let pairType = TypeRef.structure(parts.pair)
        let locals = LoopLocals(resolver: self, at: at)
        let pairs = locals.variable("$pairs", .array(pairType), mutable: false)
        let needle = locals.variable("$key", parts.key, mutable: false)
        let found = locals.variable("$found", .int, mutable: false)
        let resultType: TypeRef = defaultValue == nil ? .optional(parts.value) : parts.value
        let result = locals.variable("", resultType)
        let stored = Expr(.field(Expr(.subscriptGet(locals.read(pairs), locals.read(found)), type: pairType, position: at), 1), type: parts.value, position: at)
        let present: Expr = defaultValue == nil ? Expr(.optionalWrap(stored), type: resultType, position: at) : stored
        let absent = defaultValue ?? Expr(.nilLiteral, type: resultType, position: at)
        return locals.value([
            .declare(needle, key),
            .declare(pairs, asArray(base, element: pairType)),
            .declare(found, hashedIndex(in: locals.read(pairs), element: pairType, of: locals.read(needle), keyed: true, at: at)),
            .ifElse([.boolean(isPresent(locals.read(found), at: at))], then: [locals.assign(result, present)], otherwise: [locals.assign(result, absent)]),
        ], result: result)
    }

    func dictionaryWrite(_ place: Expr, operatorName: String, value: FoldedExpr, at: Int32) throws -> Stmt? {
        if let read = dictionaryReads[ObjectIdentifier(place)], read.defaultValue == nil {
            guard operatorName == "=" else {
                throw failure(.typeMismatch, at: at, item: "'\(operatorName)' on an optional dictionary value", alternative: "write dict[key, default: 0] \(operatorName) value")
            }
            let newValue = try coerceResolved(try resolveFolded(value, expected: .optional(read.valueType)), to: .optional(read.valueType), at: value.position(using: self))
            return try dictionarySet(read, newValue: newValue, at: at)
        }
        guard let rewritten = try dictionaryElementPlace(place, at: at) else { return nil }
        try requireMutable(rewritten.place, at: at, item: "dictionary value")
        if operatorName != "=", solver.shallow(rewritten.place.type) == .date {
            return try dateChangeThroughDictionary(rewritten, operatorName: operatorName, value: value, at: at)
        }
        let statement = try storeStatement(operatorName, place: rewritten.place, value: value, at: at)
        try checkExclusiveAccess(rewritten, in: [], at: at)
        let locals = LoopLocals(resolver: self, at: at)
        switch statement {
        case .assign(let target, let source, let position):
            let held = locals.variable("$value", source.type, mutable: false)
            return .block(rewritten.keyStatements + [.declare(held, source)] + rewritten.insertion + [.assign(target: target, value: locals.read(held), position: position)])
        case .compoundAssign(let operation, let target, let source, let position):
            let held = locals.variable("$value", source.type, mutable: false)
            return .block(rewritten.keyStatements + [.declare(held, source)] + rewritten.insertion + [.compoundAssign(operation, target: target, value: locals.read(held), position: position)])
        default:
            return .block(rewritten.keyStatements + rewritten.insertion + [statement])
        }
    }

    private func dateChangeThroughDictionary(_ rewritten: DictionaryElementPlace, operatorName: String, value: FoldedExpr, at: Int32) throws -> Stmt {
        guard compoundOperators[operatorName] != nil else {
            throw failure(.unsupportedSyntax, at: at, item: "operator \(operatorName)")
        }
        let seconds = try resolveFolded(value, expected: .double)
        let locals = LoopLocals(resolver: self, at: at)
        let held = locals.variable("$value", seconds.type, mutable: false)
        let changed = try dateArithmetic(String(operatorName.dropLast()), left: rewritten.place, right: locals.read(held), at: at)
        try checkExclusiveAccess(rewritten, in: [seconds], at: at)
        return .block(rewritten.keyStatements + [.declare(held, seconds)] + rewritten.insertion + [.assign(target: rewritten.place, value: changed, position: at)])
    }

    private func dictionarySet(_ read: DictionaryRead, newValue: Expr, at: Int32) throws -> Stmt {
        try requireMutable(read.base, at: at, item: "subscript assignment on an immutable dictionary")
        try requireStablePlace(read.base, item: "subscript assignment", at: at)
        let pairType = TypeRef.structure(read.pair)
        let locals = LoopLocals(resolver: self, at: at)
        let key = locals.variable("$key", read.keyType, mutable: false)
        let held = locals.variable("$value", .optional(read.valueType), mutable: false)
        let unwrapped = locals.variable("$unwrapped", read.valueType, mutable: false)
        let found = locals.variable("$found", .int, mutable: false)
        let pairs = { self.asArray(read.base, element: pairType) }
        let entry = Expr(.structInit(read.pair, [locals.read(key), locals.read(unwrapped)]), type: pairType, position: at)
        let stored = Expr(.field(Expr(.subscriptGet(pairs(), locals.read(found)), type: pairType, position: at), 1), type: read.valueType, position: at)
        let append = Stmt.expression(Expr(.builtin(.arrayAppend, [pairs(), entry]), type: .void, position: at))
        let remove = Stmt.expression(Expr(.builtin(.arrayRemoveAt, [pairs(), locals.read(found)]), type: pairType, position: at))
        return .block([
            .declare(key, read.key),
            .declare(held, newValue),
            .declare(found, hashedIndex(in: pairs(), element: pairType, of: locals.read(key), keyed: true, at: at)),
            .ifElse(
                [.optionalBinding(unwrapped, locals.read(held))],
                then: [.ifElse([.boolean(isAbsent(locals.read(found), at: at))], then: [append], otherwise: [.assign(target: stored, value: locals.read(unwrapped), position: at)])],
                otherwise: [.ifElse([.boolean(isPresent(locals.read(found), at: at))], then: [remove], otherwise: [])]
            ),
        ])
    }

    struct DictionaryElementPlace {
        let keyStatements: [Stmt]
        let insertion: [Stmt]
        let place: Expr
        let root: Variable?
        let defaultValue: Expr
    }

    func checkExclusiveAccess(_ rewritten: DictionaryElementPlace, in expressions: [Expr], at: Int32) throws {
        guard let root = rewritten.root else { return }
        var allowed: Set<ObjectIdentifier> = []
        collectReads(of: root, in: rewritten.place, into: &allowed)
        var found: Set<ObjectIdentifier> = []
        for expression in expressions + [rewritten.defaultValue] {
            collectReads(of: root, in: expression, into: &found)
        }
        if !found.isSubset(of: allowed) {
            throw failure(.overlappingAccess, at: at, item: "overlapping accesses to '\(root.name)'", alternative: "read the dictionary into a local before changing it")
        }
    }

    private func collectReads(of root: Variable, in expression: Expr, into found: inout Set<ObjectIdentifier>) {
        if case .variable(let variable) = expression.kind, variable === root {
            found.insert(ObjectIdentifier(expression))
        }
        if case .closure(let function) = expression.kind, function.captures.contains(where: { $0 === root }) {
            found.insert(ObjectIdentifier(expression))
        }
        for child in expression.children {
            collectReads(of: root, in: child, into: &found)
        }
    }

    func dictionaryElementPlace(_ place: Expr, at: Int32) throws -> DictionaryElementPlace? {
        if let read = dictionaryReads[ObjectIdentifier(place)] {
            guard let defaultValue = read.defaultValue else {
                throw failure(.unsupportedSyntax, at: at, item: "changing an optional dictionary value in place", alternative: "write dict[key, default: value] to change it in place, or assign dict[key] = value")
            }
            try requireMutable(read.base, at: at, item: "change through an immutable dictionary")
            try requireStablePlace(read.base, item: "dictionary change", at: at)
            let pairType = TypeRef.structure(read.pair)
            let locals = LoopLocals(resolver: self, at: at)
            let key = locals.variable("$key", read.keyType, mutable: false)
            let found = locals.variable("$found", .int)
            let pairs = { self.asArray(read.base, element: pairType) }
            let entry = Expr(.structInit(read.pair, [locals.read(key), defaultValue]), type: pairType, position: at)
            let count = Expr(.builtin(.arrayCount, [pairs()]), type: .int, position: at)
            let insertion: [Stmt] = [
                .declare(found, hashedIndex(in: pairs(), element: pairType, of: locals.read(key), keyed: true, at: at)),
                .ifElse([.boolean(isAbsent(locals.read(found), at: at))], then: [
                    .expression(Expr(.builtin(.arrayAppend, [pairs(), entry]), type: .void, position: at)),
                    locals.assign(found, Expr(.arithmetic(.subtract, count, locals.integer(1)), type: .int, position: at)),
                ], otherwise: []),
            ]
            let element = Expr(.field(Expr(.subscriptGet(pairs(), locals.read(found)), type: pairType, position: at), 1), type: read.valueType, position: at)
            return DictionaryElementPlace(keyStatements: [.declare(key, read.key)], insertion: insertion, place: element, root: read.base.rootVariable, defaultValue: defaultValue)
        }
        switch place.kind {
        case .field(let base, let index):
            guard let inner = try dictionaryElementPlace(base, at: at) else { return nil }
            return DictionaryElementPlace(
                keyStatements: inner.keyStatements, insertion: inner.insertion, place: Expr(.field(inner.place, index), type: place.type, position: place.position),
                root: inner.root, defaultValue: inner.defaultValue
            )
        case .subscriptGet(let base, let index):
            guard let inner = try dictionaryElementPlace(base, at: at) else { return nil }
            return DictionaryElementPlace(
                keyStatements: inner.keyStatements, insertion: inner.insertion, place: Expr(.subscriptGet(inner.place, index), type: place.type, position: place.position),
                root: inner.root, defaultValue: inner.defaultValue
            )
        default:
            return nil
        }
    }

    func mutatingCallThroughDictionary(base: Expr, name: String, at: Int32, call: (Expr) throws -> Expr) throws -> Expr? {
        guard mutatingMethodNames.contains(name) || isMutatingMethod(name, of: base.type),
              let rewritten = try dictionaryElementPlace(base, at: at) else {
            return nil
        }
        let result = try call(rewritten.place)
        let locals = LoopLocals(resolver: self, at: at)
        let value = locals.variable("", result.type)
        guard let hoisted = argumentsHoisted(from: result, keeping: rewritten.place, locals: locals) else {
            try checkExclusiveAccess(rewritten, in: [result], at: at)
            return locals.value(rewritten.keyStatements + rewritten.insertion + [locals.assign(value, result)], result: value)
        }
        try checkExclusiveAccess(rewritten, in: [], at: at)
        return locals.value(rewritten.keyStatements + hoisted.declarations + rewritten.insertion + [locals.assign(value, hoisted.call)], result: value)
    }

    private func argumentsHoisted(from call: Expr, keeping place: Expr, locals: LoopLocals) -> (declarations: [Stmt], call: Expr)? {
        func hoist(_ arguments: [Expr]) -> (declarations: [Stmt], arguments: [Expr])? {
            var declarations: [Stmt] = []
            var kept: [Expr] = []
            for argument in arguments {
                if contains(place, in: argument) {
                    kept.append(argument)
                    continue
                }
                if case .defaultArgument = argument.kind { return nil }
                let held = locals.variable("$argument", argument.type, mutable: false)
                declarations.append(.declare(held, argument))
                kept.append(locals.read(held))
            }
            return (declarations, kept)
        }
        switch call.kind {
        case .builtin(let builtin, let arguments):
            guard let hoisted = hoist(arguments) else { return nil }
            return (hoisted.declarations, Expr(.builtin(builtin, hoisted.arguments), type: call.type, position: call.position))
        case .mutatingCall(let function, let target, let arguments) where target === place:
            guard let hoisted = hoist(arguments) else { return nil }
            return (hoisted.declarations, Expr(.mutatingCall(function, target: target, hoisted.arguments), type: call.type, position: call.position))
        case .viewStatements(let statements, let result):
            guard statements.count == 1, case .compoundAssign(let operation, let target, let operand, let position) = statements[0], target === place,
                  let hoisted = hoist([operand]) else { return nil }
            let statement = Stmt.compoundAssign(operation, target: target, value: hoisted.arguments[0], position: position)
            return (hoisted.declarations, Expr(.viewStatements([statement], result: result), type: call.type, position: call.position))
        default:
            return nil
        }
    }

    private func contains(_ place: Expr, in expression: Expr) -> Bool {
        expression === place || expression.children.contains { contains(place, in: $0) }
    }

    private func isMutatingMethod(_ name: String, of type: TypeRef) -> Bool {
        guard let table = membersTable(of: type), let methods = table.methods[name] else { return false }
        return methods.contains { $0.isMutating }
    }

    func dictionaryMember(_ name: String, base: Expr, pair: TypeRef, at: Int32) throws -> Expr {
        guard let parts = dictionaryParts(base.type) else { throw ResolveAbort() }
        let pairs = asArray(base, element: pair)
        switch name {
        case "count", "isEmpty", "first":
            return try valueMember(name, base: pairs, at: at)
        case "keys", "values":
            let field = name == "keys" ? 0 : 1
            let fieldType = name == "keys" ? parts.key : parts.value
            let locals = LoopLocals(resolver: self, at: at)
            let item = locals.variable("$pair", pair, mutable: false)
            let result = locals.variable("", .array(fieldType))
            let append = Expr(.builtin(.arrayAppend, [locals.read(result), Expr(.field(locals.read(item), field), type: fieldType, position: at)]), type: .void, position: at)
            let value = locals.value([
                locals.assign(result, Expr(.arrayLiteral([]), type: .array(fieldType), position: at)),
                .forArray(item, array: pairs, body: [.expression(append)], target: JumpTarget()),
            ], result: result)
            return Expr(value.kind, type: .sequence(name == "keys" ? .dictionaryKeys : .dictionaryValues, fieldType), position: at)
        default:
            throw failure(.unsupportedMember, at: at, item: "Dictionary.\(name)", alternative: dictionaryMemberAlternative)
        }
    }

    func dictionaryMethod(_ name: String, base: Expr, pair pairType: TypeRef, _ callArguments: CallArguments, at: Int32) throws -> Expr {
        guard let parts = dictionaryParts(base.type) else { throw ResolveAbort() }
        let pairs = asArray(base, element: pairType)
        switch name {
        case "filter":
            let filtered = try predicateLoop(.filter, base: pairs, element: pairType, callArguments, at: at)
            return Expr(filtered.kind, type: base.type, position: at)
        case "removeAll" where callArguments.items.isEmpty:
            try requireMutable(base, at: at, item: "removeAll on an immutable dictionary")
            return Expr(.builtin(.arrayRemoveAll, [pairs]), type: .void, position: at)
        case "removeValue":
            guard callArguments.items.count == 1, callArguments.items[0].label == "forKey" else {
                throw failure(.wrongArguments, at: at, item: "removeValue takes forKey: a key")
            }
            try requireMutable(base, at: at, item: "removeValue on an immutable dictionary")
            try requireStablePlace(base, item: "removeValue", at: at)
            let key = try coerce(try expression(callArguments.items[0].value, expected: parts.key), to: parts.key, syntax: callArguments.items[0].value)
            let locals = LoopLocals(resolver: self, at: at)
            let needle = locals.variable("$key", parts.key, mutable: false)
            let found = locals.variable("$found", .int, mutable: false)
            let result = locals.variable("", .optional(parts.value))
            let removed = Expr(.field(Expr(.builtin(.arrayRemoveAt, [asArray(base, element: pairType), locals.read(found)]), type: pairType, position: at), 1), type: parts.value, position: at)
            return locals.value([
                .declare(needle, key),
                .declare(found, hashedIndex(in: asArray(base, element: pairType), element: pairType, of: locals.read(needle), keyed: true, at: at)),
                locals.assign(result, Expr(.nilLiteral, type: .optional(parts.value), position: at)),
                .ifElse([.boolean(isPresent(locals.read(found), at: at))], then: [locals.assign(result, Expr(.optionalWrap(removed), type: .optional(parts.value), position: at))], otherwise: []),
            ], result: result)
        case "updateValue":
            guard callArguments.items.count == 2, callArguments.items[0].label == nil, callArguments.items[1].label == "forKey" else {
                throw failure(.wrongArguments, at: at, item: "updateValue takes a value and forKey: a key")
            }
            try requireMutable(base, at: at, item: "updateValue on an immutable dictionary")
            try requireStablePlace(base, item: "updateValue", at: at)
            let value = try coerce(try expression(callArguments.items[0].value, expected: parts.value), to: parts.value, syntax: callArguments.items[0].value)
            let key = try coerce(try expression(callArguments.items[1].value, expected: parts.key), to: parts.key, syntax: callArguments.items[1].value)
            let locals = LoopLocals(resolver: self, at: at)
            let newValue = locals.variable("$value", parts.value, mutable: false)
            let newKey = locals.variable("$key", parts.key, mutable: false)
            let found = locals.variable("$found", .int, mutable: false)
            let result = locals.variable("", .optional(parts.value))
            let entries = { self.asArray(base, element: pairType) }
            let stored = Expr(.field(Expr(.subscriptGet(entries(), locals.read(found)), type: pairType, position: at), 1), type: parts.value, position: at)
            let entry = Expr(.structInit(parts.pair, [locals.read(newKey), locals.read(newValue)]), type: pairType, position: at)
            return locals.value([
                .declare(newValue, value),
                .declare(newKey, key),
                .declare(found, hashedIndex(in: entries(), element: pairType, of: locals.read(newKey), keyed: true, at: at)),
                locals.assign(result, Expr(.nilLiteral, type: .optional(parts.value), position: at)),
                .ifElse([.boolean(isPresent(locals.read(found), at: at))], then: [
                    locals.assign(result, Expr(.optionalWrap(stored), type: .optional(parts.value), position: at)),
                    .assign(target: stored, value: locals.read(newValue), position: at),
                ], otherwise: [.expression(Expr(.builtin(.arrayAppend, [entries(), entry]), type: .void, position: at))]),
            ], result: result)
        case "mapValues", "compactMapValues":
            let isCompact = name == "compactMapValues"
            let mapped = solver.fresh()
            let function = try closureArgument(callArguments, label: nil, type: .function(parameters: [parts.value], result: isCompact ? .optional(mapped) : mapped), name: name, at: at)
            deferredChecks.append(.inferred(mapped, item: "\(name) result", position: at))
            let resultPair = keyValuePair(key: parts.key, value: mapped)
            let resultPairType = TypeRef.structure(resultPair)
            let locals = LoopLocals(resolver: self, at: at)
            let callee = locals.variable("$transform", function.type, mutable: false)
            let item = locals.variable("$pair", pairType, mutable: false)
            let transformed = locals.variable("$mapped", mapped, mutable: false)
            let result = locals.variable("", .array(resultPairType))
            let call = locals.call(callee, [Expr(.field(locals.read(item), 1), type: parts.value, position: at)], result: isCompact ? .optional(mapped) : mapped)
            let entry = { (value: Expr) in
                Expr(.structInit(resultPair, [Expr(.field(locals.read(item), 0), type: parts.key, position: at), value]), type: resultPairType, position: at)
            }
            let body: [Stmt] = isCompact
                ? [.ifElse([.optionalBinding(transformed, call)], then: [.expression(Expr(.builtin(.arrayAppend, [locals.read(result), entry(locals.read(transformed))]), type: .void, position: at))], otherwise: [])]
                : [.expression(Expr(.builtin(.arrayAppend, [locals.read(result), entry(call)]), type: .void, position: at))]
            let value = locals.value([
                .declare(callee, function),
                locals.assign(result, Expr(.arrayLiteral([]), type: .array(resultPairType), position: at)),
                .forArray(item, array: pairs, body: body, target: JumpTarget()),
            ], result: result)
            return Expr(value.kind, type: .sequence(.dictionary, resultPairType), position: at)
        case "reduce" where callArguments.items.first?.label == "into":
            return try reduceInto(base: pairs, element: pairType, callArguments, at: at)
        case _ where pairSequenceMethods.contains(name):
            if name == "contains", !isPredicateCall(callArguments) {
                throw failure(.typeMismatch, at: at, item: "contains on a dictionary, whose elements are not Equatable", alternative: "write dict[key] != nil or contains(where:)")
            }
            return try arrayMethod(name, base: pairs, element: pairType, callArguments, at: at)
        default:
            throw failure(.unsupportedMember, at: at, item: "Dictionary.\(name)", alternative: dictionaryMemberAlternative)
        }
    }

    func dictionaryViewMember(_ name: String, kind: SequenceKind, base: Expr, element: TypeRef, at: Int32) throws -> Expr {
        switch name {
        case "count", "isEmpty", "first":
            return try valueMember(name, base: asArray(base, element: element), at: at)
        default:
            throw failure(.unsupportedMember, at: at, item: "\(solver.describe(base.type)).\(name)", alternative: "wrap it in Array(...) first")
        }
    }

    func dictionaryViewMethod(_ name: String, kind: SequenceKind, base: Expr, element: TypeRef, _ callArguments: CallArguments, at: Int32) throws -> Expr {
        let elements = asArray(base, element: element)
        if name == "contains", !isPredicateCall(callArguments) {
            guard callArguments.items.count == 1, let argument = callArguments.items.first, argument.label == nil else {
                throw failure(.wrongArguments, at: at, item: "contains takes one unlabeled argument")
            }
            let value = try coerce(try expression(argument.value, expected: element), to: element, syntax: argument.value)
            deferredChecks.append(.containable(element, method: "contains", position: at))
            return isPresent(hashedIndex(in: elements, element: element, of: value, keyed: false, at: at), at: at)
        }
        if name == "contains" {
            return try predicateLoop(.contains, base: elements, element: element, callArguments, at: at)
        }
        if name == "reduce", callArguments.items.first?.label == "into" {
            return try reduceInto(base: elements, element: element, callArguments, at: at)
        }
        guard viewSequenceMethods.contains(name) else {
            throw failure(.unsupportedMember, at: at, item: "\(solver.describe(base.type)).\(name)", alternative: "wrap it in Array(...) first")
        }
        return try arrayMethod(name, base: elements, element: element, callArguments, at: at)
    }
}

extension Resolver {
    func reduceInto(base: Expr, element: TypeRef, _ callArguments: CallArguments, at: Int32) throws -> Expr {
        guard callArguments.items.count == 2, callArguments.items[0].label == "into", callArguments.items[1].label == nil,
              let closure = callArguments.items[1].value.as(ClosureExprSyntax.self) else {
            throw failure(.wrongArguments, at: at, item: "reduce(into:) takes an initial value and a closure literal")
        }
        let finder = InlinedClosureChecker(viewMode: .sourceAccurate)
        finder.walk(closure.statements)
        if let jump = finder.forbidden {
            throw failure(.unsupportedSyntax, at: position(of: jump), item: "\(text(of: jump)) in a reduce(into:) closure", alternative: "use if and else instead")
        }
        let names = try reduceIntoNames(closure, at: at)
        if let capture = accumulatorCapture(names.accumulator, in: closure) {
            throw failure(
                .unsupportedSyntax, at: position(of: capture), item: "a closure or local function that captures the reduce(into:) accumulator \(names.accumulator)",
                alternative: "change the accumulator directly in the reduce(into:) closure"
            )
        }
        let initial = try expression(callArguments.items[0].value)
        if solver.isPoisoned(initial.type) { throw ResolveAbort() }
        let locals = LoopLocals(resolver: self, at: at)
        let source = locals.variable("$elements", base.type, mutable: false)
        let accumulator = Variable(name: names.accumulator, isMutable: true, type: initial.type, owner: currentFunction)
        let item = Variable(name: names.element, isMutable: false, type: element, owner: currentFunction)
        let result = locals.variable("", initial.type)
        let body = try withScope { () throws -> [Stmt] in
            if closure.signature == nil { scope.shorthandClosure = closure.id }
            if names.accumulator != "_" { scope.variables[names.accumulator] = accumulator }
            if names.element != "_" { scope.variables[names.element] = item }
            return statements(closure.statements, isTopLevel: false)
        }
        return locals.value([
            .declare(source, base),
            .declare(accumulator, initial),
            .forArray(item, array: locals.read(source), body: body, target: JumpTarget()),
            locals.assign(result, Expr(.variable(accumulator), type: initial.type, position: at)),
        ], result: result)
    }

    private func reduceIntoNames(_ closure: ClosureExprSyntax, at: Int32) throws -> (accumulator: String, element: String) {
        guard let signature = closure.signature else {
            let used = shorthandParameterCount(closure)
            guard used == 2 else {
                throw failure(.typeMismatch, at: at, item: "reduce(into:) closure uses \(used) of its 2 arguments", alternative: "use both $0 and $1, or name them, as in { result, item in }")
            }
            return ("$0", "$1")
        }
        guard signature.attributes.isEmpty, signature.capture == nil, signature.effectSpecifiers == nil, signature.returnClause == nil else {
            throw failure(.unsupportedSyntax, at: position(of: signature), item: "reduce(into:) closure signature \(text(of: signature))")
        }
        var names: [String] = []
        switch signature.parameterClause {
        case .simpleInput(let parameters)?:
            names = parameters.map { $0.name.text }
        case .parameterClause(let clause)?:
            guard clause.parameters.allSatisfy({ $0.type == nil }) else {
                throw failure(.unsupportedSyntax, at: position(of: clause), item: "typed reduce(into:) closure parameters", alternative: "leave out the parameter types")
            }
            names = clause.parameters.map { $0.secondName?.text ?? $0.firstName.text }
        case nil:
            break
        }
        guard names.count == 2 else {
            throw failure(.typeMismatch, at: at, item: "reduce(into:) closure takes \(names.count) parameters, expected 2")
        }
        return (names[0], names[1])
    }
}

extension Resolver {
    func accumulatorCapture(_ name: String, in closure: ClosureExprSyntax) -> Syntax? {
        guard name != "_", !name.hasPrefix("$") else { return nil }
        let finder = AccumulatorCaptureFinder(name: name)
        finder.walk(closure.statements)
        return finder.found
    }
}

private final class AccumulatorCaptureFinder: SyntaxVisitor {
    let name: String
    var found: Syntax?
    private var nesting = 0

    init(name: String) {
        self.name = name
        super.init(viewMode: .sourceAccurate)
    }

    override func visit(_ node: ClosureExprSyntax) -> SyntaxVisitorContinueKind { nesting += 1; return .visitChildren }
    override func visitPost(_ node: ClosureExprSyntax) { nesting -= 1 }
    override func visit(_ node: FunctionDeclSyntax) -> SyntaxVisitorContinueKind { nesting += 1; return .visitChildren }
    override func visitPost(_ node: FunctionDeclSyntax) { nesting -= 1 }

    override func visit(_ node: DeclReferenceExprSyntax) -> SyntaxVisitorContinueKind {
        if nesting > 0, found == nil, node.baseName.text == name { found = Syntax(node) }
        return .visitChildren
    }
}

private final class InlinedClosureChecker: SyntaxVisitor {
    var forbidden: Syntax?
    private var loops = 0
    private var switches = 0
    private var labels: Set<String> = []

    override func visit(_ node: LabeledStmtSyntax) -> SyntaxVisitorContinueKind { labels.insert(node.label.text); return .visitChildren }
    override func visitPost(_ node: LabeledStmtSyntax) { labels.remove(node.label.text) }

    override func visit(_ node: ClosureExprSyntax) -> SyntaxVisitorContinueKind { .skipChildren }
    override func visit(_ node: FunctionDeclSyntax) -> SyntaxVisitorContinueKind { .skipChildren }

    override func visit(_ node: ReturnStmtSyntax) -> SyntaxVisitorContinueKind {
        if forbidden == nil { forbidden = Syntax(node) }
        return .skipChildren
    }

    override func visit(_ node: BreakStmtSyntax) -> SyntaxVisitorContinueKind {
        let leaves = node.label.map { !labels.contains($0.text) } ?? (loops == 0 && switches == 0)
        if leaves, forbidden == nil { forbidden = Syntax(node) }
        return .skipChildren
    }

    override func visit(_ node: ContinueStmtSyntax) -> SyntaxVisitorContinueKind {
        let leaves = node.label.map { !labels.contains($0.text) } ?? (loops == 0)
        if leaves, forbidden == nil { forbidden = Syntax(node) }
        return .skipChildren
    }

    override func visit(_ node: ForStmtSyntax) -> SyntaxVisitorContinueKind { loops += 1; return .visitChildren }
    override func visitPost(_ node: ForStmtSyntax) { loops -= 1 }
    override func visit(_ node: WhileStmtSyntax) -> SyntaxVisitorContinueKind { loops += 1; return .visitChildren }
    override func visitPost(_ node: WhileStmtSyntax) { loops -= 1 }
    override func visit(_ node: RepeatStmtSyntax) -> SyntaxVisitorContinueKind { loops += 1; return .visitChildren }
    override func visitPost(_ node: RepeatStmtSyntax) { loops -= 1 }
    override func visit(_ node: SwitchExprSyntax) -> SyntaxVisitorContinueKind { switches += 1; return .visitChildren }
    override func visitPost(_ node: SwitchExprSyntax) { switches -= 1 }
}
