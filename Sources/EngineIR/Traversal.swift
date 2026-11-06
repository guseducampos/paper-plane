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
             .functionReference, .fieldDefault:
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
             .optionalWrap(let value), .defaultArgument(let value), .stateValue(let value),
             .stateSlot(_, let value), .viewScope(_, let value):
            return [value]
        case .arithmetic(_, let left, let right), .comparison(_, let left, let right), .logicalAnd(let left, let right),
             .logicalOr(let left, let right), .nilCoalesce(let left, let right), .optionalFallback(let left, let right),
             .subscriptGet(let left, let right):
            return [left, right]
        case .ternary(let condition, let then, let otherwise):
            return [condition, then, otherwise]
        case .optionalChain(let base, _, let body):
            return [base, body]
        case .forEachViews(_, let source, let id, let body):
            return source.expressions + [id] + body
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
        case .builtin(.arrayAppend, let arguments), .builtin(.arrayRemoveLast, let arguments):
            if isTarget(arguments[0]) { return true }
        case .optionalChain(let base, let binding, let body):
            if isTarget(base), body.mutates(where: { $0.rootVariable === binding }) { return true }
        default:
            break
        }
        return children.contains { $0.mutates(where: isTarget) }
    }
}
