import EngineDiagnostics
import EngineIR
import SwiftSyntax

private let sequenceMethods: Set<String> = [
    "map", "filter", "compactMap", "flatMap", "forEach", "reduce", "contains", "allSatisfy", "first", "min", "max",
    "sorted", "joined", "count", "enumerated", "prefix", "suffix", "dropFirst", "dropLast", "reversed", "randomElement", "shuffled",
]
private let wrapInArray = "wrap it in Array(...) first"

struct StrideArguments {
    let start: Expr
    let end: Expr
    let step: Expr
    let through: Bool
}

extension Resolver {
    func asArray(_ value: Expr, element: TypeRef) -> Expr {
        Expr(value.kind, type: .array(element), position: value.position)
    }

    func iterableArray(_ value: Expr) -> (array: Expr, element: TypeRef)? {
        switch solver.shallow(value.type) {
        case .array(let element):
            return (value, element)
        case .sequence(_, let element):
            return (asArray(value, element: element), element)
        case .range(let closed):
            return (library(.rangeArray, [value, boolConstant(closed, at: value.position)], .array(.int), at: value.position), .int)
        case .string, .substring:
            return (characterArray(value, at: value.position), .character)
        default:
            return nil
        }
    }

    func sequenceMember(_ name: String, kind: SequenceKind, base: Expr, element: TypeRef, at: Int32) throws -> Expr {
        switch kind {
        case .set: return try setMember(name, base: base, element: element, at: at)
        case .dictionary: return try dictionaryMember(name, base: base, pair: element, at: at)
        case .dictionaryKeys, .dictionaryValues: return try dictionaryViewMember(name, kind: kind, base: base, element: element, at: at)
        default: break
        }
        switch name {
        case "count", "isEmpty", "first", "last":
            return try valueMember(name, base: asArray(base, element: element), at: at)
        default:
            if kind == .indexSet { throw unsupportedIndexSetMember(name, at: at) }
            throw failure(.unsupportedMember, at: at, item: "\(solver.describe(base.type)).\(name)", alternative: wrapInArray)
        }
    }

    func sequenceMethod(_ name: String, kind: SequenceKind, base: Expr, element: TypeRef, _ callArguments: CallArguments, at: Int32) throws -> Expr {
        switch kind {
        case .set: return try setMethod(name, base: base, element: element, callArguments, at: at)
        case .dictionary: return try dictionaryMethod(name, base: base, pair: element, callArguments, at: at)
        case .dictionaryKeys, .dictionaryValues: return try dictionaryViewMethod(name, kind: kind, base: base, element: element, callArguments, at: at)
        default: break
        }
        if kind == .indexSet, !indexSetMethodIsSupported(name) {
            throw unsupportedIndexSetMember(name, at: at)
        }
        guard sequenceMethods.contains(name) else {
            throw failure(.unsupportedMember, at: at, item: "\(solver.describe(base.type)).\(name)", alternative: wrapInArray)
        }
        let result = try arrayMethod(name, base: asArray(base, element: element), element: element, callArguments, at: at)
        if kind == .reversed, case .sequence(.arraySlice, let sliced) = solver.shallow(result.type) {
            result.type = .sequence(.reversed, sliced)
        }
        return result
    }

    func rangeMember(_ name: String, closed: Bool, base: Expr, at: Int32) throws -> Expr {
        switch name {
        case "lowerBound": return library(.rangeLowerBound, [base], .int, at: at)
        case "upperBound": return library(.rangeUpperBound, [base], .int, at: at)
        case "count": return library(.rangeCount, [base, boolConstant(closed, at: at)], .int, at: at)
        case "isEmpty":
            let locals = LoopLocals(resolver: self, at: at)
            let range = locals.variable("$range", base.type, mutable: false)
            let result = locals.variable("", .bool)
            let lower = library(.rangeLowerBound, [locals.read(range)], .int, at: at)
            let upper = library(.rangeUpperBound, [locals.read(range)], .int, at: at)
            let isEmpty = closed ? boolConstant(false, at: at) : Expr(.comparison(.equal, lower, upper), type: .bool, position: at)
            return locals.value([.declare(range, base), locals.assign(result, isEmpty)], result: result)
        default:
            throw failure(.unsupportedMember, at: at, item: "\(solver.describe(base.type)).\(name)")
        }
    }

    func rangeMethod(_ name: String, closed: Bool, base: Expr, _ callArguments: CallArguments, at: Int32) throws -> Expr {
        if name == "contains", !isPredicateCall(callArguments) {
            guard callArguments.items.count == 1, let argument = callArguments.items.first, argument.label == nil else {
                throw failure(.wrongArguments, at: at, item: "contains takes one unlabeled argument")
            }
            let value = try coerce(try expression(argument.value, expected: .int), to: .int, syntax: argument.value)
            let locals = LoopLocals(resolver: self, at: at)
            let range = locals.variable("$range", base.type, mutable: false)
            let needle = locals.variable("$needle", .int, mutable: false)
            let result = locals.variable("", .bool)
            let lower = library(.rangeLowerBound, [locals.read(range)], .int, at: at)
            let upper = library(.rangeUpperBound, [locals.read(range)], .int, at: at)
            let aboveLower = Expr(.comparison(.lessOrEqual, lower, locals.read(needle)), type: .bool, position: at)
            let belowUpper = Expr(.comparison(closed ? .lessOrEqual : .less, locals.read(needle), upper), type: .bool, position: at)
            let statements: [Stmt] = [
                .declare(range, base),
                .declare(needle, value),
                locals.assign(result, Expr(.logicalAnd(aboveLower, belowUpper), type: .bool, position: at)),
            ]
            return locals.value(statements, result: result)
        }
        guard sequenceMethods.contains(name), !rangeSliceMethods.contains(name) else {
            throw failure(.unsupportedMember, at: at, item: "\(solver.describe(base.type)).\(name)", alternative: wrapInArray)
        }
        let array = library(.rangeArray, [base, boolConstant(closed, at: at)], .array(.int), at: at)
        return try arrayMethod(name, base: array, element: .int, callArguments, at: at)
    }

    func rangeValue(_ left: FoldedExpr, _ right: FoldedExpr, closed: Bool, at: Int32) throws -> Expr {
        let lower = try resolveFolded(left, expected: .int)
        let upper = try resolveFolded(right, expected: .int)
        guard solver.unify(lower.type, .int), solver.unify(upper.type, .int) else {
            if solver.isPoisoned(lower.type) || solver.isPoisoned(upper.type) { throw ResolveAbort() }
            throw failure(.unsupportedType, at: at, item: "range of \(solver.describe(lower.type))", alternative: "use Int bounds, or write the range directly where it is used")
        }
        return library(.makeRange, [lower, upper], .range(closed: closed), at: at)
    }

    func extendedArrayMethod(_ name: String, base: Expr, element: TypeRef, _ callArguments: CallArguments, at: Int32) throws -> Expr? {
        switch name {
        case "append" where callArguments.items.first?.label == "contentsOf":
            guard callArguments.items.count == 1, let argument = callArguments.items.first else {
                throw failure(.wrongArguments, at: at, item: "append(contentsOf:) takes one sequence")
            }
            try requireMutable(base, at: at, item: "append on an immutable array")
            let value = try expression(argument.value, expected: base.type)
            guard let other = iterableArray(value), solver.unify(other.element, element) else {
                return Expr(.builtin(.library(.arrayAppendContents), [base, try coerce(value, to: base.type, syntax: argument.value)]), type: .void, position: at)
            }
            return library(.arrayAppendContents, [base, other.array], .void, at: at)
        case "prefix", "suffix", "dropFirst", "dropLast":
            let count = try sliceCount(callArguments, name: name, at: at)
            let functions: [String: LibraryFunction] = ["prefix": .arrayPrefix, "suffix": .arraySuffix, "dropFirst": .arrayDropFirst, "dropLast": .arrayDropLast]
            return library(functions[name] ?? .arrayPrefix, [base, count], .sequence(.arraySlice, element), at: at)
        case "reversed":
            try noArguments(callArguments, name: name, at: at)
            return library(.arrayReversed, [base], .sequence(.reversed, element), at: at)
        case "flatMap":
            return try flatMapLoop(base: base, element: element, callArguments, at: at)
        case "count" where isPredicateCall(callArguments):
            return try countLoop(base: base, element: element, callArguments, at: at)
        case "swapAt":
            guard callArguments.items.count == 2, callArguments.items.allSatisfy({ $0.label == nil }) else {
                throw failure(.wrongArguments, at: at, item: "swapAt takes two indexes")
            }
            try requireMutable(base, at: at, item: "swapAt on an immutable array")
            let first = try coerce(try expression(callArguments.items[0].value, expected: .int), to: .int, syntax: callArguments.items[0].value)
            let second = try coerce(try expression(callArguments.items[1].value, expected: .int), to: .int, syntax: callArguments.items[1].value)
            return library(.arraySwapAt, [base, first, second], .void, at: at)
        case "shuffle":
            try noArguments(callArguments, name: name, at: at)
            try requireMutable(base, at: at, item: "shuffle on an immutable array")
            return library(.arrayShuffle, [base], .void, at: at)
        case "shuffled":
            try noArguments(callArguments, name: name, at: at)
            let locals = LoopLocals(resolver: self, at: at)
            let copy = locals.variable("", base.type)
            return locals.value([locals.assign(copy, base), .expression(library(.arrayShuffle, [locals.read(copy)], .void, at: at))], result: copy)
        case "randomElement":
            try noArguments(callArguments, name: name, at: at)
            return randomElement(base: base, element: element, at: at)
        case "sort":
            return try sortInPlace(base: base, element: element, callArguments, at: at)
        case "removeFirst" where !callArguments.items.isEmpty, "removeLast" where !callArguments.items.isEmpty:
            guard callArguments.items.count == 1, let argument = callArguments.items.first, argument.label == nil else {
                throw failure(.wrongArguments, at: at, item: "\(name) takes a count")
            }
            try requireMutable(base, at: at, item: "\(name) on an immutable array")
            let count = try coerce(try expression(argument.value, expected: .int), to: .int, syntax: argument.value)
            return library(name == "removeFirst" ? .arrayRemoveFirst : .arrayRemoveLast, [base, count], .void, at: at)
        case "lastIndex":
            return try lastIndexLoop(base: base, element: element, callArguments, at: at)
        default:
            return nil
        }
    }

    private func flatMapLoop(base: Expr, element: TypeRef, _ callArguments: CallArguments, at: Int32) throws -> Expr {
        let mapped = solver.fresh()
        let resultType = TypeRef.array(mapped)
        let function = try closureArgument(callArguments, label: nil, type: .function(parameters: [element], result: resultType), name: "flatMap", at: at)
        deferredChecks.append(.inferred(resultType, item: "flatMap result", position: at))
        let result = Variable(name: "", isMutable: true, type: resultType, owner: currentFunction)
        let resultExpr = Expr(.variable(result), type: resultType, position: at)
        let initial = Expr(.arrayLiteral([]), type: resultType, position: at)
        return loopValue(base: base, element: element, function: function, functionResult: resultType, result: result, initial: initial, at: at) { _, call, _ in
            [.expression(self.library(.arrayAppendContents, [resultExpr, call], .void, at: at))]
        }
    }

    private func countLoop(base: Expr, element: TypeRef, _ callArguments: CallArguments, at: Int32) throws -> Expr {
        let function = try closureArgument(callArguments, label: "where", type: .function(parameters: [element], result: .bool), name: "count", at: at)
        let result = Variable(name: "", isMutable: true, type: .int, owner: currentFunction)
        let resultExpr = Expr(.variable(result), type: .int, position: at)
        return loopValue(base: base, element: element, function: function, functionResult: .bool, result: result, initial: integerConstant(0, at: at), at: at) { _, call, _ in
            [.ifElse([.boolean(call)], then: [.compoundAssign(.add, target: resultExpr, value: self.integerConstant(1, at: at), position: at)], otherwise: [])]
        }
    }

    private func randomElement(base: Expr, element: TypeRef, at: Int32) -> Expr {
        let locals = LoopLocals(resolver: self, at: at)
        let array = locals.variable("$array", base.type, mutable: false)
        let result = locals.variable("", .optional(element))
        let count = Expr(.builtin(.arrayCount, [locals.read(array)]), type: .int, position: at)
        let index = library(.randomInt, [integerConstant(0, at: at), count, boolConstant(false, at: at)], .int, at: at)
        let picked = Expr(.subscriptGet(locals.read(array), index), type: element, position: at)
        let isEmpty = Expr(.builtin(.arrayIsEmpty, [locals.read(array)]), type: .bool, position: at)
        let statements: [Stmt] = [
            .declare(array, base),
            locals.assign(result, Expr(.nilLiteral, type: .optional(element), position: at)),
            .ifElse([.boolean(isEmpty)], then: [], otherwise: [locals.assign(result, Expr(.optionalWrap(picked), type: .optional(element), position: at))]),
        ]
        return locals.value(statements, result: result)
    }

    private func sortInPlace(base: Expr, element: TypeRef, _ callArguments: CallArguments, at: Int32) throws -> Expr {
        guard isPlainPlace(base) else {
            throw failure(.unsupportedSyntax, at: at, item: "sort on a subscripted array", alternative: "copy the element into a variable first")
        }
        try requireMutable(base, at: at, item: "sort on an immutable array")
        let sorted = try sortedLoop(base: base, element: element, callArguments, at: at)
        if let root = placeRoot(of: base), captures(root, in: sorted) {
            throw failure(.overlappingAccess, at: at, item: "overlapping accesses to '\(root.name)'", alternative: "read the array before calling sort(by:)")
        }
        let locals = LoopLocals(resolver: self, at: at)
        let done = locals.variable("", .void)
        return locals.value([.assign(target: base, value: sorted, position: at)], result: done)
    }

    private func captures(_ root: Variable, in expression: Expr) -> Bool {
        if case .closure(let function) = expression.kind, function.captures.contains(where: { $0 === root }) {
            return true
        }
        return expression.children.contains { captures(root, in: $0) }
    }

    private func lastIndexLoop(base: Expr, element: TypeRef, _ callArguments: CallArguments, at: Int32) throws -> Expr {
        let locals = LoopLocals(resolver: self, at: at)
        let array = locals.variable("$array", base.type, mutable: false)
        let result = locals.variable("", .optional(.int))
        let index = locals.variable("$index", .int)
        let loop = JumpTarget()
        let item = Expr(.subscriptGet(locals.read(array), locals.read(index)), type: element, position: at)
        var setup: [Stmt] = []
        let matches: Expr
        if callArguments.items.count == 1, let argument = callArguments.items.first, argument.label == "of" {
            let needle = locals.variable("$needle", element, mutable: false)
            let value = try coerce(try expression(argument.value, expected: element), to: element, syntax: argument.value)
            deferredChecks.append(.containable(element, method: "lastIndex(of:)", position: at))
            setup = [.declare(needle, value)]
            matches = Expr(.comparison(.equal, item, locals.read(needle)), type: .bool, position: at)
        } else {
            let function = try closureArgument(callArguments, label: "where", type: .function(parameters: [element], result: .bool), name: "lastIndex", at: at)
            let callee = locals.variable("$body", function.type, mutable: false)
            setup = [.declare(callee, function)]
            matches = locals.call(callee, [item], result: .bool)
        }
        let count = Expr(.builtin(.arrayCount, [locals.read(array)]), type: .int, position: at)
        let start = Expr(.arithmetic(.subtract, count, locals.integer(1)), type: .int, position: at)
        let inRange = Expr(.comparison(.greaterOrEqual, locals.read(index), locals.integer(0)), type: .bool, position: at)
        let found = Expr(.optionalWrap(locals.read(index)), type: .optional(.int), position: at)
        let body: [Stmt] = [
            .ifElse([.boolean(matches)], then: [locals.assign(result, found), .breakTo(loop)], otherwise: []),
            .compoundAssign(.subtract, target: locals.read(index), value: locals.integer(1), position: at),
        ]
        let statements: [Stmt] = [.declare(array, base)] + setup + [
            locals.assign(result, Expr(.nilLiteral, type: .optional(.int), position: at)),
            .declare(index, start),
            .whileLoop([.boolean(inRange)], body: body, target: loop),
        ]
        return locals.value(statements, result: result)
    }

    func strideArguments(_ syntax: ExprSyntax) throws -> StrideArguments? {
        guard let call = syntax.as(FunctionCallExprSyntax.self), let callee = call.calledExpression.as(DeclReferenceExprSyntax.self),
              callee.baseName.text == "stride", lookup("stride") == nil, visibleGlobalFunctions("stride") == nil else { return nil }
        let at = position(of: callee)
        let labels = call.arguments.map { $0.label?.text }
        guard call.trailingClosure == nil, labels == ["from", "to", "by"] || labels == ["from", "through", "by"] else {
            throw failure(.unsupportedMember, at: at, item: "stride(\(labels.map { "\($0 ?? "_"):" }.joined()))", alternative: "write stride(from:to:by:) or stride(from:through:by:)")
        }
        let values = try call.arguments.map { argument -> Expr in
            let start = solver.variableCount
            let value = try expression(argument.expression, expected: .int)
            solver.applyLiteralDefaults(from: start)
            guard solver.shallow(value.type) == .int else {
                if solver.isPoisoned(value.type) { throw ResolveAbort() }
                throw failure(.unsupportedType, at: position(of: argument), item: "stride over \(solver.describe(value.type))", alternative: "use Int bounds and step")
            }
            return value
        }
        return StrideArguments(start: values[0], end: values[1], step: values[2], through: labels[1] == "through")
    }

    func strideLoop(_ stride: StrideArguments, variable: Variable, body: [Stmt], target: JumpTarget, at: Int32) -> Stmt {
        let locals = LoopLocals(resolver: self, at: at)
        let end = locals.variable("$end", .int, mutable: false)
        let step = locals.variable("$step", .int, mutable: false)
        let current = locals.variable("$current", .int)
        let done = locals.variable("$done", .bool)
        let ascending = Expr(.comparison(.greater, locals.read(step), locals.integer(0)), type: .bool, position: at)
        let pastEnd = Expr(
            .ternary(
                ascending,
                Expr(.comparison(.greaterOrEqual, locals.read(current), locals.read(end)), type: .bool, position: at),
                Expr(.comparison(.lessOrEqual, locals.read(current), locals.read(end)), type: .bool, position: at)
            ),
            type: .bool,
            position: at
        )
        let overflows = library(.strideOverflows, [locals.read(current), locals.read(step)], .bool, at: at)
        let next = Expr(.arithmetic(.add, locals.read(current), locals.read(step)), type: .int, position: at)
        let advance = Stmt.ifElse([.boolean(overflows)], then: [locals.assign(done, boolConstant(true, at: at))], otherwise: [locals.assign(current, next)])
        let atEnd = Expr(.comparison(.notEqual, locals.read(current), locals.read(end)), type: .bool, position: at)
        let reachedEnd: [Stmt] = stride.through
            ? [.ifElse([.boolean(atEnd)], then: [.breakTo(target)], otherwise: []), locals.assign(done, boolConstant(true, at: at))]
            : [.breakTo(target)]
        let loopBody: [Stmt] = [
            .declare(variable, locals.read(current)),
            .ifElse([.boolean(pastEnd)], then: reachedEnd, otherwise: [advance]),
        ] + body
        let notDone = Expr(.logicalNot(locals.read(done)), type: .bool, position: at)
        return .block([
            .declare(current, stride.start),
            .declare(end, stride.end),
            .declare(step, stride.step),
            .expression(library(.checkStride, [locals.read(step)], .void, at: at)),
            .declare(done, boolConstant(false, at: at)),
            .whileLoop([.boolean(notDone)], body: loopBody, target: target),
        ])
    }

    func strideArray(_ stride: StrideArguments, at: Int32) -> Expr {
        let locals = LoopLocals(resolver: self, at: at)
        let result = locals.variable("", .array(.int))
        let element = locals.variable("$element", .int, mutable: false)
        let append = Expr(.builtin(.arrayAppend, [locals.read(result), locals.read(element)]), type: .void, position: at)
        let loop = strideLoop(stride, variable: element, body: [.expression(append)], target: JumpTarget(), at: at)
        return locals.value([locals.assign(result, Expr(.arrayLiteral([]), type: .array(.int), position: at)), loop], result: result)
    }
}

extension Resolver {
    func arrayInitializer(_ callArguments: CallArguments, expected: TypeRef?, at: Int32) throws -> Expr {
        let items = callArguments.items
        if items.count == 2, items[0].label == "repeating", items[1].label == "count" {
            var expectedElement: TypeRef?
            if let expected, case .array(let element) = solver.shallow(expected) { expectedElement = element }
            let value = try expression(items[0].value, expected: expectedElement)
            let count = try coerce(try expression(items[1].value, expected: .int), to: .int, syntax: items[1].value)
            return library(.arrayRepeating, [value, count], .array(value.type), at: at)
        }
        guard items.count == 1, let argument = items.first, argument.label == nil else {
            throw failure(.unsupportedMember, at: at, item: "Array(\(labelList(callArguments)))", alternative: "write Array(sequence) or Array(repeating:count:)")
        }
        if let stride = try strideArguments(argument.value) {
            return strideArray(stride, at: at)
        }
        let value = try expression(argument.value)
        guard let source = iterableArray(enumeratedPairs(value)?.pairs ?? value) else {
            if solver.isPoisoned(value.type) { throw ResolveAbort() }
            throw failure(.unsupportedSyntax, at: at, item: "Array(\(text(of: argument.value)))", alternative: "pass an array, a slice or a range")
        }
        let copy = Variable(name: "", isMutable: true, type: source.array.type, owner: currentFunction)
        let store = Stmt.assign(target: Expr(.variable(copy), type: source.array.type, position: at), value: source.array, position: at)
        return Expr(.viewStatements([store], result: copy), type: source.array.type, position: at)
    }
}

private let rangeSliceMethods: Set<String> = ["prefix", "suffix", "dropFirst", "dropLast"]

extension Resolver {
    func optionalMap(base: Expr, wrapped: TypeRef, _ callArguments: CallArguments, at: Int32) throws -> Expr {
        let mapped = solver.fresh()
        let function = try closureArgument(callArguments, label: nil, type: .function(parameters: [wrapped], result: mapped), name: "map", at: at)
        deferredChecks.append(.inferred(mapped, item: "map result", position: at))
        let locals = LoopLocals(resolver: self, at: at)
        let receiver = locals.variable("$receiver", base.type, mutable: false)
        let callee = locals.variable("$body", function.type, mutable: false)
        let value = locals.variable("$value", wrapped, mutable: false)
        let result = locals.variable("", .optional(mapped))
        let call = locals.call(callee, [locals.read(value)], result: mapped)
        let statements: [Stmt] = [
            .declare(receiver, base),
            .declare(callee, function),
            locals.assign(result, Expr(.nilLiteral, type: .optional(mapped), position: at)),
            .ifElse([.optionalBinding(value, locals.read(receiver))], then: [locals.assign(result, Expr(.optionalWrap(call), type: .optional(mapped), position: at))], otherwise: []),
        ]
        return locals.value(statements, result: result)
    }

    func optionalFlatMap(base: Expr, wrapped: TypeRef, _ callArguments: CallArguments, at: Int32) throws -> Expr {
        let mapped = solver.fresh()
        let function = try closureArgument(callArguments, label: nil, type: .function(parameters: [wrapped], result: .optional(mapped)), name: "flatMap", at: at)
        deferredChecks.append(.inferred(mapped, item: "flatMap result", position: at))
        let locals = LoopLocals(resolver: self, at: at)
        let receiver = locals.variable("$receiver", base.type, mutable: false)
        let callee = locals.variable("$body", function.type, mutable: false)
        let value = locals.variable("$value", wrapped, mutable: false)
        let result = locals.variable("", .optional(mapped))
        let call = locals.call(callee, [locals.read(value)], result: .optional(mapped))
        let statements: [Stmt] = [
            .declare(receiver, base),
            .declare(callee, function),
            locals.assign(result, Expr(.nilLiteral, type: .optional(mapped), position: at)),
            .ifElse([.optionalBinding(value, locals.read(receiver))], then: [locals.assign(result, call)], otherwise: []),
        ]
        return locals.value(statements, result: result)
    }
}
