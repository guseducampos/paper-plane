extension ProjectionStep {
    public var index: Expr? {
        if case .index(let value) = self { return value }
        return nil
    }
}

extension Array where Element == Condition {
    public var literalValue: Bool? {
        guard count == 1, case .boolean(let value) = self[0] else { return nil }
        return value.literalValue
    }
}

extension Expr {
    public var literalValue: Bool? {
        if case .boolLiteral(let value) = kind { return value }
        return nil
    }

    public var children: [Expr] {
        switch kind {
        case .integerLiteral, .floatLiteral, .boolLiteral, .stringLiteral, .nilLiteral, .variable, .closure,
             .functionReference, .fieldDefault, .defaultArgument:
            return []
        case .interpolation(let parts), .arrayLiteral(let parts), .structInit(_, let parts), .enumCase(_, _, let parts),
             .call(_, let parts), .localCall(_, _, let parts), .builtin(_, let parts):
            return parts
        case .view(_, let arguments):
            return arguments.compactMap { $0 }
        case .mutatingCall(_, let target, let parts):
            return [target] + parts
        case .closureCall(let callee, let parts):
            return [callee] + parts
        case .field(let value, _), .isNil(let value, _), .negate(let value), .logicalNot(let value), .forceUnwrap(let value),
             .optionalWrap(let value), .stateValue(let value), .bindingValue(let value), .constantBinding(let value),
             .stateSlot(_, let value, _), .viewScope(_, let value):
            return [value]
        case .projection(let base, let steps):
            return [base] + steps.compactMap(\.index)
        case .keyedViewScope(let key, let value):
            return [key, value]
        case .arithmetic(_, let left, let right), .comparison(_, let left, let right), .logicalAnd(let left, let right),
             .logicalOr(let left, let right), .nilCoalesce(let left, let right), .optionalFallback(let left, let right),
             .subscriptGet(let left, let right):
            return [left, right]
        case .ternary(let condition, let then, let otherwise):
            return [condition, then, otherwise]
        case .optionalChain(let base, _, let body):
            return [base, body]
        case .forEachViews(_, let source, let id, _, let body):
            return source.expressions + [id] + body
        case .lazyForEachViews(let rows):
            return rows.source.expressions + [rows.id] + rows.body
        case .lazyRow:
            return []
        case .viewStatements(let body, _):
            return body.flatMap(\.expressions)
        case .checkedCall(let call, let failed):
            return [call, failed]
        case .optionalTry(let value, let recover):
            return [value] + recover.expressions
        case .forcedTry(let value):
            return [value]
        }
    }

    public var rootVariable: Variable? {
        switch kind {
        case .variable(let variable):
            return variable
        case .field(let base, _), .subscriptGet(let base, _), .forceUnwrap(let base):
            return base.rootVariable
        default:
            return nil
        }
    }

    public func mutates(where isTarget: (Expr) -> Bool) -> Bool {
        switch kind {
        case .mutatingCall(_, let target, _):
            if isTarget(target) { return true }
        case .builtin(.arrayAppend, let arguments), .builtin(.arrayRemoveLast, let arguments), .builtin(.boolToggle, let arguments),
             .builtin(.arrayInsert, let arguments), .builtin(.arrayRemoveAt, let arguments), .builtin(.arrayRemoveAll, let arguments):
            if isTarget(arguments[0]) { return true }
        case .builtin(.library(let function), let arguments) where function.mutatesFirstArgument:
            if isTarget(arguments[0]) { return true }
        case .optionalChain(let base, let binding, let body):
            if isTarget(base), body.mutates(where: { $0.rootVariable === binding }) { return true }
        case .viewStatements(let body, _):
            if body.contains(where: { $0.assigns(where: isTarget) }) { return true }
        default:
            break
        }
        return children.contains { $0.mutates(where: isTarget) }
    }
}

extension Condition {
    public var expressions: [Expr] {
        switch self {
        case .boolean(let value), .optionalBinding(_, let value): [value]
        case .pattern(let pattern, let value): [value] + pattern.expressions
        }
    }

    public var boundVariables: [Variable] {
        switch self {
        case .boolean: []
        case .optionalBinding(let variable, _): [variable]
        case .pattern(let pattern, _): pattern.boundVariables
        }
    }
}

extension Pattern {
    public var boundVariables: [Variable] {
        switch self {
        case .binding(let variable): [variable]
        case .enumCase(_, let payload): payload.flatMap(\.boundVariables)
        case .optionalSome(let wrapped): wrapped.boundVariables
        case .wildcard, .value, .range, .optionalNone: []
        }
    }

    public var expressions: [Expr] {
        switch self {
        case .wildcard, .binding, .optionalNone: []
        case .optionalSome(let wrapped): wrapped.expressions
        case .value(let value): [value]
        case .range(let lower, let upper, _): [lower, upper]
        case .enumCase(_, let payload): payload.flatMap(\.expressions)
        }
    }
}

extension Stmt {
    public var expressions: [Expr] {
        switch self {
        case .expression(let value), .declare(_, let value):
            return [value]
        case .assign(let target, let value, _), .delegateInitialization(let target, let value, _),
             .compoundAssign(_, let target, let value, _):
            return [target, value]
        case .ifElse(let conditions, let then, let otherwise):
            return conditions.flatMap(\.expressions) + then.flatMap(\.expressions) + otherwise.flatMap(\.expressions)
        case .guardElse(let conditions, let otherwise):
            return conditions.flatMap(\.expressions) + otherwise.flatMap(\.expressions)
        case .whileLoop(let conditions, let body, _):
            return conditions.flatMap(\.expressions) + body.flatMap(\.expressions)
        case .repeatWhile(let body, let condition, _):
            return body.flatMap(\.expressions) + [condition]
        case .forRange(_, let lower, let upper, _, let body, _, _):
            return [lower, upper] + body.flatMap(\.expressions)
        case .forArray(_, let array, let body, _):
            return [array] + body.flatMap(\.expressions)
        case .switchOver(let subject, let cases, _):
            return [subject] + cases.flatMap { switchCase in
                switchCase.patterns.flatMap(\.expressions) + (switchCase.guardCondition.map { [$0] } ?? [])
                    + switchCase.body.flatMap(\.expressions)
            }
        case .breakTo, .continueTo, .localFunction:
            return []
        case .returnValue(let value, _):
            return value.map { [$0] } ?? []
        case .block(let body):
            return body.flatMap(\.expressions)
        case .optionalChained(let base, _, let body):
            return [base] + body.flatMap(\.expressions)
        case .throwError(let store):
            return store.expressions
        case .doCatch(let body, let dispatch):
            return body.flatMap(\.expressions) + dispatch.flatMap(\.expressions)
        }
    }
}

extension Stmt {
    public func assigns(where isTarget: (Expr) -> Bool) -> Bool {
        switch self {
        case .assign(let target, _, _), .compoundAssign(_, let target, _, _), .delegateInitialization(let target, _, _):
            return isTarget(target)
        case .optionalChained(let base, let binding, let body):
            if isTarget(base), body.contains(where: { $0.assigns(where: { $0.rootVariable === binding }) }) { return true }
            return body.contains { $0.assigns(where: isTarget) }
        case .ifElse(_, let then, let otherwise):
            return (then + otherwise).contains { $0.assigns(where: isTarget) }
        case .guardElse(_, let body), .whileLoop(_, let body, _), .repeatWhile(let body, _, _), .forRange(_, _, _, _, let body, _, _),
             .forArray(_, _, let body, _), .block(let body):
            return body.contains { $0.assigns(where: isTarget) }
        case .switchOver(_, let cases, _):
            return cases.contains { $0.body.contains { $0.assigns(where: isTarget) } }
        case .doCatch(let body, let dispatch):
            return (body + dispatch).contains { $0.assigns(where: isTarget) }
        case .throwError(let store):
            return store.assigns(where: isTarget)
        case .expression, .declare, .breakTo, .continueTo, .returnValue, .localFunction:
            return false
        }
    }
}
