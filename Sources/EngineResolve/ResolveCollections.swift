import EngineDiagnostics
import EngineIR
import SwiftSyntax

enum PredicateLoop {
    case contains
    case first
    case allSatisfy
    case filter
}

extension Resolver {
    func isPredicateCall(_ callArguments: CallArguments) -> Bool {
        guard callArguments.items.count == 1, let argument = callArguments.items.first else { return false }
        return argument.label == "where" || argument.isTrailingClosure
    }

    private func functionArgument(_ callArguments: CallArguments, labels: Set<String?>, type: TypeRef, name: String, at: Int32) throws -> Expr {
        guard callArguments.items.count == 1, let argument = callArguments.items.first, labels.contains(argument.label),
              argument.label != nil || argument.isTrailingClosure || !labels.contains("where") else {
            throw failure(.wrongArguments, at: at, item: "\(name) takes one closure")
        }
        return try coerce(try expression(argument.value, expected: type), to: type, syntax: argument.value)
    }

    func loopValue(
        base: Expr,
        element: TypeRef,
        function: Expr,
        functionResult: TypeRef,
        result: Variable,
        initial: Expr,
        at: Int32,
        body: (_ element: Expr, _ call: Expr, _ loop: JumpTarget) -> [Stmt]
    ) -> Expr {
        let array = Variable(name: "$array", isMutable: false, type: base.type, owner: currentFunction)
        let callee = Variable(name: "$body", isMutable: false, type: function.type, owner: currentFunction)
        let item = Variable(name: "$element", isMutable: false, type: element, owner: currentFunction)
        let itemExpr = Expr(.variable(item), type: element, position: at)
        let loop = JumpTarget()
        let call = Expr(.closureCall(Expr(.variable(callee), type: function.type, position: at), [itemExpr]), type: functionResult, position: at)
        let statements: [Stmt] = [
            .declare(array, base),
            .declare(callee, function),
            .assign(target: Expr(.variable(result), type: result.type, position: at), value: initial, position: at),
            .forArray(item, array: Expr(.variable(array), type: base.type, position: at), body: body(itemExpr, call, loop), target: loop),
        ]
        return Expr(.viewStatements(statements, result: result), type: result.type, position: at)
    }

    func predicateLoop(_ kind: PredicateLoop, base: Expr, element: TypeRef, _ callArguments: CallArguments, at: Int32) throws -> Expr {
        let labels: Set<String?> = kind == .allSatisfy || kind == .filter ? [nil] : [nil, "where"]
        let function = try functionArgument(callArguments, labels: labels, type: .function(parameters: [element], result: .bool), name: "predicate", at: at)
        let resultType: TypeRef
        let initial: Expr
        switch kind {
        case .contains:
            resultType = .bool
            initial = Expr(.boolLiteral(false), type: .bool, position: at)
        case .allSatisfy:
            resultType = .bool
            initial = Expr(.boolLiteral(true), type: .bool, position: at)
        case .first:
            resultType = .optional(element)
            initial = Expr(.nilLiteral, type: .optional(element), position: at)
        case .filter:
            resultType = base.type
            initial = Expr(.arrayLiteral([]), type: base.type, position: at)
        }
        let result = Variable(name: "", isMutable: true, type: resultType, owner: currentFunction)
        let resultExpr = Expr(.variable(result), type: resultType, position: at)
        func stop(with value: Expr, loop: JumpTarget) -> [Stmt] {
            [.assign(target: resultExpr, value: value, position: at), .breakTo(loop)]
        }
        return loopValue(base: base, element: element, function: function, functionResult: .bool, result: result, initial: initial, at: at) { item, call, loop in
            switch kind {
            case .contains:
                return [.ifElse([.boolean(call)], then: stop(with: Expr(.boolLiteral(true), type: .bool, position: at), loop: loop), otherwise: [])]
            case .allSatisfy:
                let failed = Expr(.logicalNot(call), type: .bool, position: at)
                return [.ifElse([.boolean(failed)], then: stop(with: Expr(.boolLiteral(false), type: .bool, position: at), loop: loop), otherwise: [])]
            case .first:
                return [.ifElse([.boolean(call)], then: stop(with: Expr(.optionalWrap(item), type: resultType, position: at), loop: loop), otherwise: [])]
            case .filter:
                let append = Expr(.builtin(.arrayAppend, [resultExpr, item]), type: .void, position: at)
                return [.ifElse([.boolean(call)], then: [.expression(append)], otherwise: [])]
            }
        }
    }

    func mapLoop(base: Expr, element: TypeRef, _ callArguments: CallArguments, at: Int32) throws -> Expr {
        let mapped = solver.fresh()
        if let hint = mapResultHint {
            mapResultHint = nil
            _ = solver.unify(mapped, hint)
        }
        let function = try functionArgument(callArguments, labels: [nil], type: .function(parameters: [element], result: mapped), name: "map", at: at)
        let resultType = TypeRef.array(mapped)
        deferredChecks.append(.inferred(resultType, item: "map result", position: at))
        let result = Variable(name: "", isMutable: true, type: resultType, owner: currentFunction)
        let resultExpr = Expr(.variable(result), type: resultType, position: at)
        let initial = Expr(.arrayLiteral([]), type: resultType, position: at)
        return loopValue(base: base, element: element, function: function, functionResult: mapped, result: result, initial: initial, at: at) { _, call, _ in
            [.expression(Expr(.builtin(.arrayAppend, [resultExpr, call]), type: .void, position: at))]
        }
    }

    func reduceLoop(base: Expr, element: TypeRef, _ callArguments: CallArguments, at: Int32) throws -> Expr {
        if callArguments.items.first?.label == "into" {
            return try reduceInto(base: base, element: element, callArguments, at: at)
        }
        guard callArguments.items.count == 2, callArguments.items.allSatisfy({ $0.label == nil }) else {
            throw failure(.wrongArguments, at: at, item: "reduce takes an initial value and a closure")
        }
        let initial = try expression(callArguments.items[0].value)
        let accumulated = initial.type
        let functionType = TypeRef.function(parameters: [accumulated, element], result: accumulated)
        let closureSyntax = callArguments.items[1].value
        let result = Variable(name: "", isMutable: true, type: accumulated, owner: currentFunction)
        let resultExpr = Expr(.variable(result), type: accumulated, position: at)
        let array = Variable(name: "$array", isMutable: false, type: base.type, owner: currentFunction)
        let callee = Variable(name: "$body", isMutable: false, type: functionType, owner: currentFunction)
        let item = Variable(name: "$element", isMutable: false, type: element, owner: currentFunction)
        let itemExpr = Expr(.variable(item), type: element, position: at)
        var setup: [Stmt] = []
        let call: Expr
        if let reduction = try operatorReduction(closureSyntax, accumulated: accumulated, element: element, at: at) {
            call = Expr(.arithmetic(reduction, resultExpr, itemExpr), type: accumulated, position: at)
        } else {
            let function = try coerce(try expression(closureSyntax, expected: functionType), to: functionType, syntax: closureSyntax)
            setup = [.declare(callee, function)]
            call = Expr(.closureCall(Expr(.variable(callee), type: functionType, position: at), [resultExpr, itemExpr]), type: accumulated, position: at)
        }
        let statements: [Stmt] = [
            .declare(array, base),
            .assign(target: resultExpr, value: initial, position: at),
        ] + setup + [
            .forArray(item, array: Expr(.variable(array), type: base.type, position: at), body: [
                .assign(target: resultExpr, value: call, position: at),
            ], target: JumpTarget()),
        ]
        return Expr(.viewStatements(statements, result: result), type: accumulated, position: at)
    }
}

struct LoopLocals {
    let resolver: Resolver
    let at: Int32

    func variable(_ name: String, _ type: TypeRef, mutable: Bool = true) -> Variable {
        Variable(name: name, isMutable: mutable, type: type, owner: resolver.currentFunction)
    }

    func read(_ variable: Variable) -> Expr {
        Expr(.variable(variable), type: variable.type, position: at)
    }

    func integer(_ value: Int) -> Expr {
        Expr(.integerLiteral(value, Double(value)), type: .int, position: at)
    }

    func assign(_ variable: Variable, _ value: Expr) -> Stmt {
        .assign(target: read(variable), value: value, position: at)
    }

    func call(_ function: Variable, _ arguments: [Expr], result: TypeRef) -> Expr {
        Expr(.closureCall(read(function), arguments), type: result, position: at)
    }

    func value(_ statements: [Stmt], result: Variable) -> Expr {
        Expr(.viewStatements(statements, result: result), type: result.type, position: at)
    }
}

enum OrderingArgument {
    case natural
    case comparison(ComparisonOperator)
    case function(Expr)
}

extension Resolver {
    func closureArgument(_ callArguments: CallArguments, label: String?, type: TypeRef, name: String, at: Int32) throws -> Expr {
        guard callArguments.items.count == 1, let argument = callArguments.items.first,
              argument.label == label || (argument.label == nil && argument.isTrailingClosure) else {
            throw failure(.wrongArguments, at: at, item: label.map { "\(name) takes one closure labeled \($0):" } ?? "\(name) takes one closure")
        }
        return try coerce(try expression(argument.value, expected: type), to: type, syntax: argument.value)
    }

    func orderingArgument(_ callArguments: CallArguments, element: TypeRef, name: String, at: Int32) throws -> OrderingArgument {
        if callArguments.items.isEmpty {
            deferredChecks.append(.comparable(element, operatorName: name, position: at))
            return .natural
        }
        if callArguments.items.count == 1, let argument = callArguments.items.first, argument.label == "by",
           let reference = argument.value.as(DeclReferenceExprSyntax.self), reference.argumentNames == nil {
            let operators: [String: ComparisonOperator] = ["<": .less, ">": .greater, "<=": .lessOrEqual, ">=": .greaterOrEqual]
            if let comparison = operators[reference.baseName.text] {
                deferredChecks.append(.comparable(element, operatorName: reference.baseName.text, position: at))
                return .comparison(comparison)
            }
        }
        let type = TypeRef.function(parameters: [element, element], result: .bool)
        return .function(try closureArgument(callArguments, label: "by", type: type, name: name, at: at))
    }

    func orderedCall(_ ordering: OrderingArgument, function: Variable?, _ first: Expr, _ second: Expr, locals: LoopLocals) -> Expr {
        switch ordering {
        case .natural:
            return Expr(.comparison(.less, first, second), type: .bool, position: locals.at)
        case .comparison(let comparison):
            return Expr(.comparison(comparison, first, second), type: .bool, position: locals.at)
        case .function:
            return locals.call(function ?? locals.variable("", .void), [first, second], result: .bool)
        }
    }

    func orderingSetup(_ ordering: OrderingArgument, locals: LoopLocals) -> (Variable?, [Stmt]) {
        guard case .function(let function) = ordering else { return (nil, []) }
        let callee = locals.variable("$order", function.type, mutable: false)
        return (callee, [.declare(callee, function)])
    }

    func sortedLoop(base: Expr, element: TypeRef, _ callArguments: CallArguments, at: Int32) throws -> Expr {
        let ordering = try orderingArgument(callArguments, element: element, name: "sorted", at: at)
        let locals = LoopLocals(resolver: self, at: at)
        let result = locals.variable("", base.type)
        let buffer = locals.variable("$buffer", base.type)
        let total = locals.variable("$total", .int)
        let (callee, setup) = orderingSetup(ordering, locals: locals)
        let builder = SortBuilder(locals: locals, element: element, elements: result, buffer: buffer) { first, second in
            self.orderedCall(ordering, function: callee, first, second, locals: locals)
        }
        let statements: [Stmt] = [locals.assign(result, base)] + setup + [
            .declare(buffer, Expr(.arrayLiteral([]), type: base.type, position: at)),
            .declare(total, Expr(.builtin(.arrayCount, [locals.read(result)]), type: .int, position: at)),
        ] + builder.sort(total: total)
        return locals.value(statements, result: result)
    }

    func extremeLoop(isMaximum: Bool, base: Expr, element: TypeRef, _ callArguments: CallArguments, at: Int32) throws -> Expr {
        let ordering = try orderingArgument(callArguments, element: element, name: isMaximum ? "max" : "min", at: at)
        let locals = LoopLocals(resolver: self, at: at)
        let array = locals.variable("$array", base.type, mutable: false)
        let result = locals.variable("", .optional(element))
        let item = locals.variable("$element", element, mutable: false)
        let current = locals.variable("$current", element, mutable: false)
        let (callee, setup) = orderingSetup(ordering, locals: locals)
        let replaces = isMaximum
            ? orderedCall(ordering, function: callee, locals.read(current), locals.read(item), locals: locals)
            : orderedCall(ordering, function: callee, locals.read(item), locals.read(current), locals: locals)
        let wrapped = Expr(.optionalWrap(locals.read(item)), type: .optional(element), position: at)
        let body: [Stmt] = [
            .ifElse(
                [.optionalBinding(current, locals.read(result))],
                then: [.ifElse([.boolean(replaces)], then: [locals.assign(result, wrapped)], otherwise: [])],
                otherwise: [locals.assign(result, wrapped)]
            ),
        ]
        let statements: [Stmt] = [.declare(array, base)] + setup + [
            locals.assign(result, Expr(.nilLiteral, type: .optional(element), position: at)),
            .forArray(item, array: locals.read(array), body: body, target: JumpTarget()),
        ]
        return locals.value(statements, result: result)
    }

    func firstIndexLoop(base: Expr, element: TypeRef, _ callArguments: CallArguments, at: Int32) throws -> Expr {
        let locals = LoopLocals(resolver: self, at: at)
        let array = locals.variable("$array", base.type, mutable: false)
        let result = locals.variable("", .optional(.int))
        let index = locals.variable("$index", .int, mutable: false)
        let loop = JumpTarget()
        let item = Expr(.subscriptGet(locals.read(array), locals.read(index)), type: element, position: at)
        var setup: [Stmt] = []
        let matches: Expr
        if callArguments.items.count == 1, let argument = callArguments.items.first, argument.label == "of" {
            let needle = locals.variable("$needle", element, mutable: false)
            let value = try coerce(try expression(argument.value, expected: element), to: element, syntax: argument.value)
            deferredChecks.append(.containable(element, method: "firstIndex(of:)", position: at))
            setup = [.declare(needle, value)]
            matches = Expr(.comparison(.equal, item, locals.read(needle)), type: .bool, position: at)
        } else {
            let type = TypeRef.function(parameters: [element], result: .bool)
            let function = try closureArgument(callArguments, label: "where", type: type, name: "firstIndex", at: at)
            let callee = locals.variable("$body", function.type, mutable: false)
            setup = [.declare(callee, function)]
            matches = locals.call(callee, [item], result: .bool)
        }
        let found = Expr(.optionalWrap(locals.read(index)), type: .optional(.int), position: at)
        let count = Expr(.builtin(.arrayCount, [locals.read(array)]), type: .int, position: at)
        let body: [Stmt] = [.ifElse([.boolean(matches)], then: [locals.assign(result, found), .breakTo(loop)], otherwise: [])]
        let statements: [Stmt] = [.declare(array, base)] + setup + [
            locals.assign(result, Expr(.nilLiteral, type: .optional(.int), position: at)),
            .forRange(index, lower: locals.integer(0), upper: count, inclusive: false, body: body, target: loop, position: at),
        ]
        return locals.value(statements, result: result)
    }

    func compactMapLoop(base: Expr, element: TypeRef, _ callArguments: CallArguments, at: Int32) throws -> Expr {
        let mapped = solver.fresh()
        let type = TypeRef.function(parameters: [element], result: .optional(mapped))
        let function = try closureArgument(callArguments, label: nil, type: type, name: "compactMap", at: at)
        let resultType = TypeRef.array(mapped)
        deferredChecks.append(.inferred(resultType, item: "compactMap result", position: at))
        let locals = LoopLocals(resolver: self, at: at)
        let result = locals.variable("", resultType)
        let unwrapped = locals.variable("$value", mapped, mutable: false)
        let initial = Expr(.arrayLiteral([]), type: resultType, position: at)
        return loopValue(base: base, element: element, function: function, functionResult: .optional(mapped), result: result, initial: initial, at: at) { _, call, _ in
            let append = Expr(.builtin(.arrayAppend, [locals.read(result), locals.read(unwrapped)]), type: .void, position: at)
            return [.ifElse([.optionalBinding(unwrapped, call)], then: [.expression(append)], otherwise: [])]
        }
    }

    func forEachLoop(base: Expr, element: TypeRef, _ callArguments: CallArguments, at: Int32) throws -> Expr {
        let type = TypeRef.function(parameters: [element], result: .void)
        let function = try closureArgument(callArguments, label: nil, type: type, name: "forEach", at: at)
        let locals = LoopLocals(resolver: self, at: at)
        let array = locals.variable("$array", base.type, mutable: false)
        let callee = locals.variable("$body", function.type, mutable: false)
        let item = locals.variable("$element", element, mutable: false)
        let done = locals.variable("", .void)
        let statements: [Stmt] = [
            .declare(array, base),
            .declare(callee, function),
            .forArray(item, array: locals.read(array), body: [.expression(locals.call(callee, [locals.read(item)], result: .void))], target: JumpTarget()),
        ]
        return locals.value(statements, result: done)
    }

    func joinedLoop(base: Expr, element: TypeRef, _ callArguments: CallArguments, at: Int32) throws -> Expr {
        guard solver.unify(element, .string) else {
            if solver.isPoisoned(element) { throw ResolveAbort() }
            throw failure(.unsupportedMember, at: at, item: "joined on [\(solver.describe(element))]", alternative: "join an array of String")
        }
        let separator: Expr
        switch callArguments.items.count {
        case 0:
            separator = Expr(.stringLiteral(""), type: .string, position: at)
        case 1 where callArguments.items[0].label == "separator":
            let syntax = callArguments.items[0].value
            separator = try coerce(try expression(syntax, expected: .string), to: .string, syntax: syntax)
        default:
            throw failure(.wrongArguments, at: at, item: "joined takes an optional separator:")
        }
        let locals = LoopLocals(resolver: self, at: at)
        let array = locals.variable("$array", base.type, mutable: false)
        let gap = locals.variable("$separator", .string, mutable: false)
        let isFirst = locals.variable("$first", .bool)
        let item = locals.variable("$element", .string, mutable: false)
        let result = locals.variable("", .string)
        func appended(_ value: Expr) -> Stmt {
            locals.assign(result, Expr(.arithmetic(.add, locals.read(result), value), type: .string, position: at))
        }
        let body: [Stmt] = [
            .ifElse(
                [.boolean(locals.read(isFirst))],
                then: [locals.assign(isFirst, Expr(.boolLiteral(false), type: .bool, position: at))],
                otherwise: [appended(locals.read(gap))]
            ),
            appended(locals.read(item)),
        ]
        let statements: [Stmt] = [
            .declare(array, base),
            .declare(gap, separator),
            .declare(isFirst, Expr(.boolLiteral(true), type: .bool, position: at)),
            locals.assign(result, Expr(.stringLiteral(""), type: .string, position: at)),
            .forArray(item, array: locals.read(array), body: body, target: JumpTarget()),
        ]
        return locals.value(statements, result: result)
    }

    func removeAllLoop(base: Expr, element: TypeRef, _ callArguments: CallArguments, at: Int32) throws -> Expr {
        guard isPlainPlace(base) else {
            throw failure(.unsupportedSyntax, at: at, item: "removeAll(where:) on a subscripted array", alternative: "copy the element into a variable first")
        }
        let type = TypeRef.function(parameters: [element], result: .bool)
        let function = try closureArgument(callArguments, label: "where", type: type, name: "removeAll", at: at)
        if case .closure(let closure) = function.kind, let root = placeRoot(of: base), closure.captures.contains(where: { $0 === root }) {
            throw failure(.overlappingAccess, at: at, item: "overlapping accesses to '\(root.name)'", alternative: "read the array before calling removeAll(where:)")
        }
        let locals = LoopLocals(resolver: self, at: at)
        let callee = locals.variable("$body", function.type, mutable: false)
        let array = locals.variable("$array", base.type, mutable: false)
        let item = locals.variable("$element", element, mutable: false)
        let kept = locals.variable("$kept", base.type)
        let call = locals.call(callee, [locals.read(item)], result: .bool)
        let append = Expr(.builtin(.arrayAppend, [locals.read(kept), locals.read(item)]), type: .void, position: at)
        let done = locals.variable("", .void)
        let statements: [Stmt] = [
            .declare(callee, function),
            .declare(array, base),
            .declare(kept, Expr(.arrayLiteral([]), type: base.type, position: at)),
            .forArray(item, array: locals.read(array), body: [.ifElse([.boolean(call)], then: [], otherwise: [.expression(append)])], target: JumpTarget()),
            .assign(target: base, value: locals.read(kept), position: at),
        ]
        return locals.value(statements, result: done)
    }

    func placeRoot(of place: Expr) -> Variable? {
        guard let root = place.rootVariable, root.name != "self" else { return nil }
        if let chained = chainBases[ObjectIdentifier(root)] {
            return placeRoot(of: chained)
        }
        return root
    }

    func isPlainPlace(_ place: Expr) -> Bool {
        switch place.kind {
        case .variable: true
        case .field(let base, _), .stateValue(let base), .bindingValue(let base): isPlainPlace(base)
        default: false
        }
    }

    func operatorReduction(_ syntax: ExprSyntax, accumulated: TypeRef, element: TypeRef, at: Int32) throws -> ArithmeticOperator? {
        guard let reference = syntax.as(DeclReferenceExprSyntax.self), reference.argumentNames == nil else { return nil }
        let operators: [String: ArithmeticOperator] = ["+": .add, "-": .subtract, "*": .multiply, "/": .divide]
        guard let found = operators[reference.baseName.text] else { return nil }
        guard solver.unify(accumulated, element) else {
            throw failure(.typeMismatch, at: at, item: "'\(reference.baseName.text)' cannot combine \(solver.describe(accumulated)) and \(solver.describe(element))")
        }
        deferredChecks.append(.arithmetic(accumulated, operatorName: reference.baseName.text, position: at))
        return found
    }
}

extension Resolver {
    func pairStructure(for element: TypeRef) -> StructDecl {
        let resolved = solver.shallow(element)
        if !solver.isUnresolved(resolved), let existing = pairStructures[resolved] {
            return existing
        }
        let structure = StructDecl(name: "(offset: Int, element: \(solver.describe(element)))")
        structure.fields = [
            StructField(name: "offset", isMutable: false, type: .int, hasDefault: false),
            StructField(name: "element", isMutable: false, type: element, hasDefault: false),
        ]
        members[ObjectIdentifier(structure)] = NominalMembers()
        structuresKeptAliveForTheirIdentifiers.append(structure)
        pairStructureIDs.insert(ObjectIdentifier(structure))
        solver.structuralPairs.insert(ObjectIdentifier(structure))
        if !solver.isUnresolved(resolved) {
            pairStructures[resolved] = structure
        }
        return structure
    }

    func enumeratedSequence(of pair: StructDecl) -> StructDecl {
        if let existing = enumeratedSequences[ObjectIdentifier(pair)] { return existing }
        let structure = StructDecl(name: "EnumeratedSequence<\(pair.name)>")
        structure.fields = [StructField(name: " pairs", isMutable: false, type: .array(.structure(pair)), hasDefault: false)]
        members[ObjectIdentifier(structure)] = NominalMembers()
        structuresKeptAliveForTheirIdentifiers.append(structure)
        enumeratedSequences[ObjectIdentifier(pair)] = structure
        enumeratedSequenceIDs.insert(ObjectIdentifier(structure))
        return structure
    }

    func enumeratedPairs(_ value: Expr) -> (pairs: Expr, element: TypeRef)? {
        guard case .structure(let structure) = solver.shallow(value.type), enumeratedSequenceIDs.contains(ObjectIdentifier(structure)),
              let field = structure.fields.first, case .array(let element) = field.type else {
            return nil
        }
        return (Expr(.field(value, 0), type: field.type, position: value.position), element)
    }

    func isPair(_ type: TypeRef) -> Bool {
        guard case .structure(let structure) = solver.shallow(type) else { return false }
        return pairStructureIDs.contains(ObjectIdentifier(structure))
    }

    func pairField(_ pair: Variable, _ field: Int, at: Int32) -> Expr {
        recordUse(of: pair)
        guard case .structure(let structure) = solver.shallow(pair.type), field < structure.fields.count else {
            return Expr(.variable(pair), type: pair.type, position: at)
        }
        return Expr(.field(Expr(.variable(pair), type: pair.type, position: at), field), type: structure.fields[field].type, position: at)
    }

    func bindPairAliases(_ names: [String?], to pair: Variable, in target: Scope, at: Int32) throws {
        for (field, name) in names.enumerated() {
            guard let name else { continue }
            if target.variables[name] != nil || target.aliases[name] != nil {
                throw failure(.ambiguous, at: at, item: "invalid redeclaration of '\(name)'")
            }
            target.aliases[name] = (pair, field)
        }
    }

    func enumeratedLoop(base: Expr, element: TypeRef, at: Int32) -> Expr {
        let structure = pairStructure(for: element)
        let pairType = TypeRef.structure(structure)
        let locals = LoopLocals(resolver: self, at: at)
        let array = locals.variable("$array", base.type, mutable: false)
        let item = locals.variable("$element", element, mutable: false)
        let offset = locals.variable("$offset", .int)
        let result = locals.variable("", .array(pairType))
        let pair = Expr(.structInit(structure, [locals.read(offset), locals.read(item)]), type: pairType, position: at)
        let append = Expr(.builtin(.arrayAppend, [locals.read(result), pair]), type: .void, position: at)
        let statements: [Stmt] = [
            .declare(array, base),
            .declare(offset, locals.integer(0)),
            locals.assign(result, Expr(.arrayLiteral([]), type: .array(pairType), position: at)),
            .forArray(item, array: locals.read(array), body: [
                .expression(append),
                locals.assign(offset, Expr(.arithmetic(.add, locals.read(offset), locals.integer(1)), type: .int, position: at)),
            ], target: JumpTarget()),
        ]
        let pairs = locals.value(statements, result: result)
        let sequence = enumeratedSequence(of: structure)
        return Expr(.structInit(sequence, [pairs]), type: .structure(sequence), position: at)
    }
}
