import EngineIR

struct ErrorDescriptionUse {
    let position: Int32
    let isInText: Bool
    let value: Expr
    let owner: FunctionDecl
}

struct CatchOrigin {
    let variable: Variable
    let body: [Stmt]
    let handled: HandledErrors
}

struct HandledErrors {
    var cases: Set<Int> = []
    var everything = false

    func remaining(from reaching: Set<Int>) -> Set<Int> {
        everything ? [] : reaching.subtracting(cases)
    }

    mutating func add(_ switchCase: SwitchCase) {
        guard switchCase.guardCondition == nil else { return }
        for pattern in switchCase.patterns {
            switch pattern {
            case .wildcard, .binding:
                everything = true
            case .enumCase(let index, let payload) where payload.allSatisfy(\.matchesAnything):
                cases.insert(index)
            default:
                continue
            }
        }
    }
}

extension Pattern {
    var matchesAnything: Bool {
        switch self {
        case .wildcard, .binding: true
        default: false
        }
    }
}

extension Resolver {
    func recordCatchOrigins(of cases: [SwitchCase], body: [Stmt]) {
        var handled = HandledErrors()
        for switchCase in cases {
            for pattern in switchCase.patterns {
                guard case .binding(let variable) = pattern else { continue }
                catchOrigins[ObjectIdentifier(variable)] = CatchOrigin(variable: variable, body: body, handled: handled)
            }
            handled.add(switchCase)
        }
    }
}

final class ErrorFlow {
    private let resolver: Resolver
    private let everyCase: Set<Int>
    private let errorValue: Variable?
    private var summaries: [ObjectIdentifier: Set<Int>] = [:]
    private var summariesInProgress: Set<ObjectIdentifier> = []
    private var origins: [ObjectIdentifier: Set<Int>] = [:]
    private var originsInProgress: Set<ObjectIdentifier> = []

    init(resolver: Resolver) {
        self.resolver = resolver
        everyCase = Set(resolver.anyError.cases.indices)
        errorValue = resolver.errorRegisters?.value
    }

    func reachingCases(of value: Expr) -> (cases: Set<Int>, isCaught: Bool) {
        guard case .variable(let variable) = value.kind, let reaching = reachingCases(ofCatchBinding: variable) else { return (everyCase, false) }
        return (reaching, true)
    }

    private func reachingCases(ofCatchBinding variable: Variable) -> Set<Int>? {
        let key = ObjectIdentifier(variable)
        guard let origin = resolver.catchOrigins[key], origin.variable === variable else { return nil }
        if let known = origins[key] { return known }
        guard originsInProgress.insert(key).inserted else { return everyCase }
        let reaching = origin.handled.remaining(from: thrown(origin.body, [:]))
        originsInProgress.remove(key)
        origins[key] = reaching
        return reaching
    }

    private func summary(of function: FunctionDecl) -> Set<Int> {
        let key = ObjectIdentifier(function)
        if let known = summaries[key] { return known }
        guard !function.body.isEmpty else { return function.isThrowing ? everyCase : [] }
        guard summariesInProgress.insert(key).inserted else { return everyCase }
        let thrownCases = thrown(function.body, [:])
        summariesInProgress.remove(key)
        summaries[key] = thrownCases
        return thrownCases
    }

    private func thrown(_ statements: [Stmt], _ scope: [ObjectIdentifier: Set<Int>]) -> Set<Int> {
        statements.reduce(into: Set<Int>()) { result, statement in
            result.formUnion(thrown(statement, scope))
        }
    }

    private func thrown(_ statement: Stmt, _ scope: [ObjectIdentifier: Set<Int>]) -> Set<Int> {
        switch statement {
        case .throwError(let store):
            return thrownByStore(store, scope)
        case .doCatch(let body, let dispatch):
            return thrownByDispatch(dispatch, caught: thrown(body, scope), scope)
        case .localFunction:
            return []
        case .ifElse(let conditions, let then, let otherwise):
            return thrown(conditions.flatMap(\.expressions), scope).union(thrown(then, scope)).union(thrown(otherwise, scope))
        case .guardElse(let conditions, let otherwise):
            return thrown(conditions.flatMap(\.expressions), scope).union(thrown(otherwise, scope))
        case .whileLoop(let conditions, let body, _):
            return thrown(conditions.flatMap(\.expressions), scope).union(thrown(body, scope))
        case .repeatWhile(let body, let condition, _):
            return thrown(body, scope).union(thrown([condition], scope))
        case .forRange(_, let lower, let upper, _, let body, _, _):
            return thrown([lower, upper], scope).union(thrown(body, scope))
        case .forArray(_, let array, let body, _):
            return thrown([array], scope).union(thrown(body, scope))
        case .switchOver(let subject, let cases, _):
            return cases.reduce(into: thrown([subject], scope)) { result, switchCase in
                result.formUnion(thrown(switchCase.patterns.flatMap(\.expressions) + (switchCase.guardCondition.map { [$0] } ?? []), scope))
                result.formUnion(thrown(switchCase.body, scope))
            }
        case .block(let body):
            return thrown(body, scope)
        case .optionalChained(let base, _, let body):
            return thrown([base], scope).union(thrown(body, scope))
        case .expression, .declare, .assign, .delegateInitialization, .compoundAssign, .returnValue, .breakTo, .continueTo:
            return thrown(statement.expressions, scope)
        }
    }

    private func thrownByStore(_ store: Stmt, _ scope: [ObjectIdentifier: Set<Int>]) -> Set<Int> {
        guard let boxed = storedError(in: store) else { return everyCase }
        let inside = thrown(boxed.children, scope)
        switch boxed.kind {
        case .enumCase(let declaration, let index, _) where declaration.isExistentialError:
            return inside.union([index])
        case .variable(let variable):
            return scope[ObjectIdentifier(variable)] ?? reachingCases(ofCatchBinding: variable) ?? everyCase
        default:
            return everyCase
        }
    }

    private func storedError(in store: Stmt) -> Expr? {
        guard case .block(let parts) = store, let errorValue else { return nil }
        for part in parts {
            guard case .assign(let target, let value, _) = part, case .variable(let variable) = target.kind, variable === errorValue,
                  case .optionalWrap(let boxed) = value.kind else { continue }
            return boxed
        }
        return nil
    }

    private func thrownByDispatch(_ dispatch: [Stmt], caught: Set<Int>, _ outer: [ObjectIdentifier: Set<Int>]) -> Set<Int> {
        var scope = outer
        var result = Set<Int>()
        for statement in dispatch {
            switch statement {
            case .declare(let variable, let value) where readsErrorValue(value):
                scope[ObjectIdentifier(variable)] = caught
            case .switchOver(let subject, let cases, _):
                guard case .variable(let caughtVariable) = subject.kind, scope[ObjectIdentifier(caughtVariable)] != nil else {
                    result.formUnion(thrown(statement, scope))
                    continue
                }
                var handled = HandledErrors()
                for switchCase in cases {
                    var caseScope = scope
                    let remaining = handled.remaining(from: caught)
                    caseScope[ObjectIdentifier(caughtVariable)] = remaining
                    for pattern in switchCase.patterns {
                        if case .binding(let variable) = pattern { caseScope[ObjectIdentifier(variable)] = remaining }
                    }
                    result.formUnion(thrown(switchCase.guardCondition.map { [$0] } ?? [], caseScope))
                    result.formUnion(thrown(switchCase.body, caseScope))
                    handled.add(switchCase)
                }
            default:
                result.formUnion(thrown(statement, scope))
            }
        }
        return result
    }

    private func readsErrorValue(_ value: Expr) -> Bool {
        guard case .forceUnwrap(let inner) = value.kind, case .variable(let variable) = inner.kind else { return false }
        return variable === errorValue
    }

    private func thrown(_ expressions: [Expr], _ scope: [ObjectIdentifier: Set<Int>]) -> Set<Int> {
        expressions.reduce(into: Set<Int>()) { result, expression in
            result.formUnion(thrown(expression, scope))
        }
    }

    private func thrown(_ expression: Expr, _ scope: [ObjectIdentifier: Set<Int>]) -> Set<Int> {
        switch expression.kind {
        case .checkedCall(let call, _):
            return thrown(call.children, scope).union(callee(of: call).map(summary) ?? everyCase)
        case .optionalTry, .forcedTry, .closure, .functionReference:
            return []
        case .viewStatements(let body, _):
            return thrown(body, scope)
        default:
            return thrown(expression.children, scope)
        }
    }

    private func callee(of call: Expr) -> FunctionDecl? {
        switch call.kind {
        case .call(let function, _), .mutatingCall(let function, _, _), .localCall(_, let function, _): function
        default: nil
        }
    }
}
