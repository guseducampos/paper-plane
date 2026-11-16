import EngineDiagnostics
import EngineIR
import SwiftSyntax

let deferAlternative = "write the cleanup where the work ends, before each return and after the do and catch"

extension Resolver {
    func deferBody(_ node: DeferStmtSyntax, rest: [CodeBlockItemSyntax], isTopLevel: Bool) throws -> [Stmt] {
        let at = position(of: node)
        if isTopLevel {
            throw failure(.unsupportedSyntax, at: at, item: "defer in top-level code", alternative: deferAlternative)
        }
        if let exit = firstExit(in: Syntax(node.body)) {
            throw failure(.unsupportedSyntax, at: position(of: exit), item: "\(exitName(exit)) inside defer", alternative: "keep the deferred code to plain statements that cannot leave it")
        }
        if let thrown = rest.lazy.compactMap({ self.escapingThrow(in: Syntax($0)) }).first {
            throw failure(
                .unsupportedSyntax,
                at: position(of: thrown),
                item: "defer before an error that can leave the function",
                alternative: "handle the error with do and a catch-all catch after the defer, or \(deferAlternative)"
            )
        }
        return block(node.body)
    }

    func running(_ deferred: [Stmt], around rest: [Stmt]) -> [Stmt] {
        var inner: Set<ObjectIdentifier> = []
        collectTargets(rest, into: &inner)
        return rewrite(rest, deferred: deferred, inner: inner) + [.block(deferred)]
    }

    private func rewrite(_ statements: [Stmt], deferred: [Stmt], inner: Set<ObjectIdentifier>) -> [Stmt] {
        statements.flatMap { rewrite($0, deferred: deferred, inner: inner) }
    }

    private func rewrite(_ statement: Stmt, deferred: [Stmt], inner: Set<ObjectIdentifier>) -> [Stmt] {
        func again(_ body: [Stmt]) -> [Stmt] { rewrite(body, deferred: deferred, inner: inner) }
        switch statement {
        case .returnValue(let value?, let position):
            let held = Variable(name: "", isMutable: false, type: value.type, owner: currentFunction)
            let read = Expr(.variable(held), type: value.type, position: value.position)
            return [.block([.declare(held, value), .block(deferred), .returnValue(read, position: position)])]
        case .returnValue(nil, _):
            return [.block([.block(deferred), statement])]
        case .breakTo(let target), .continueTo(let target):
            guard !inner.contains(ObjectIdentifier(target)) else { return [statement] }
            return [.block([.block(deferred), statement])]
        case .ifElse(let conditions, let then, let otherwise):
            return [.ifElse(conditions, then: again(then), otherwise: again(otherwise))]
        case .guardElse(let conditions, let otherwise):
            return [.guardElse(conditions, otherwise: again(otherwise))]
        case .whileLoop(let conditions, let body, let target):
            return [.whileLoop(conditions, body: again(body), target: target)]
        case .repeatWhile(let body, let condition, let target):
            return [.repeatWhile(body: again(body), condition: condition, target: target)]
        case .forRange(let variable, let lower, let upper, let inclusive, let body, let target, let position):
            return [.forRange(variable, lower: lower, upper: upper, inclusive: inclusive, body: again(body), target: target, position: position)]
        case .forArray(let variable, let array, let body, let target):
            return [.forArray(variable, array: array, body: again(body), target: target)]
        case .switchOver(let subject, let cases, let target):
            let rewritten = cases.map { SwitchCase(patterns: $0.patterns, guardCondition: $0.guardCondition, body: again($0.body)) }
            return [.switchOver(subject, rewritten, target: target)]
        case .block(let body):
            return [.block(again(body))]
        case .optionalChained(let base, let binding, let body):
            return [.optionalChained(base: base, binding: binding, body: again(body))]
        case .doCatch(let body, let dispatch):
            return [.doCatch(body: again(body), dispatch: again(dispatch))]
        case .throwError(let inner):
            return [.throwError(inner)]
        default:
            return [statement]
        }
    }

    private func collectTargets(_ statements: [Stmt], into targets: inout Set<ObjectIdentifier>) {
        for statement in statements {
            switch statement {
            case .whileLoop(_, let body, let target), .repeatWhile(let body, _, let target), .forArray(_, _, let body, let target):
                targets.insert(ObjectIdentifier(target))
                collectTargets(body, into: &targets)
            case .forRange(_, _, _, _, let body, let target, _):
                targets.insert(ObjectIdentifier(target))
                collectTargets(body, into: &targets)
            case .switchOver(_, let cases, let target):
                targets.insert(ObjectIdentifier(target))
                cases.forEach { collectTargets($0.body, into: &targets) }
            case .ifElse(_, let then, let otherwise):
                collectTargets(then, into: &targets)
                collectTargets(otherwise, into: &targets)
            case .guardElse(_, let otherwise):
                collectTargets(otherwise, into: &targets)
            case .block(let body), .optionalChained(_, _, let body):
                collectTargets(body, into: &targets)
            case .doCatch(let body, let dispatch):
                collectTargets(body, into: &targets)
                collectTargets(dispatch, into: &targets)
            default:
                continue
            }
        }
    }

    private func firstExit(in node: Syntax) -> Syntax? {
        if node.is(ClosureExprSyntax.self) || node.is(FunctionDeclSyntax.self) { return nil }
        if node.is(ReturnStmtSyntax.self) || node.is(BreakStmtSyntax.self) || node.is(ContinueStmtSyntax.self)
            || node.is(ThrowStmtSyntax.self) || node.is(AwaitExprSyntax.self) {
            return node
        }
        if let attempt = node.as(TryExprSyntax.self), attempt.questionOrExclamationMark == nil { return node }
        for child in node.children(viewMode: .sourceAccurate) {
            if let found = firstExit(in: child) { return found }
        }
        return nil
    }

    private func exitName(_ node: Syntax) -> String {
        if node.is(ReturnStmtSyntax.self) { return "return" }
        if node.is(BreakStmtSyntax.self) { return "break" }
        if node.is(ContinueStmtSyntax.self) { return "continue" }
        if node.is(ThrowStmtSyntax.self) { return "throw" }
        if node.is(AwaitExprSyntax.self) { return "await" }
        return "try"
    }

    private func escapingThrow(in node: Syntax) -> Syntax? {
        if node.is(ClosureExprSyntax.self) || node.is(FunctionDeclSyntax.self) { return nil }
        if let statement = node.as(DoStmtSyntax.self) {
            let catchesAll = statement.catchClauses.contains { $0.catchItems.isEmpty }
            if !catchesAll, let found = escapingThrow(in: Syntax(statement.body)) { return found }
            for clause in statement.catchClauses {
                if let found = escapingThrow(in: Syntax(clause)) { return found }
            }
            return nil
        }
        if node.is(ThrowStmtSyntax.self) { return node }
        if let attempt = node.as(TryExprSyntax.self), attempt.questionOrExclamationMark == nil { return node }
        for child in node.children(viewMode: .sourceAccurate) {
            if let found = escapingThrow(in: child) { return found }
        }
        return nil
    }
}
