import Foundation
import EngineDiagnostics
import EngineIR
import SwiftSyntax

private let genericLibraryCalls: Set<String> = ["Array", "Optional", "max", "min"]

private let transformMethodsTakingAResultClosure: Set<String> = ["map", "flatMap", "compactMap"]

extension Resolver {
    func isStringLiteralChoice(_ syntax: ExprSyntax) throws -> Bool {
        let inner = withoutParentheses(syntax)
        if inner.id != syntax.id, inner.is(StringLiteralExprSyntax.self) { return true }
        guard let sequence = inner.as(SequenceExprSyntax.self),
              sequence.elements.contains(where: { $0.is(UnresolvedTernaryExprSyntax.self) }),
              case .ternary(_, let then, let otherwise) = try fold(sequence) else {
            return false
        }
        return try isStringLiteralBranch(.leaf(then)) && isStringLiteralBranch(otherwise)
    }

    func localizedKeyChoice(_ syntax: ExprSyntax) throws -> Expr? {
        guard withoutParentheses(syntax).as(SequenceExprSyntax.self)?.elements.contains(where: { $0.is(UnresolvedTernaryExprSyntax.self) }) == true else {
            return nil
        }
        let key = TypeRef.swiftUIValue("LocalizedStringKey")
        guard probes({ try expression(syntax, expected: key) }) else { return nil }
        return try coerce(try expression(syntax, expected: key), to: key, syntax: syntax)
    }

    func contextualStringLiteral(in syntax: ExprSyntax) -> ExprSyntax? {
        contextualStringLiteral(in: Syntax(syntax))
    }

    private func contextualStringLiteral(in node: Syntax) -> ExprSyntax? {
        if let call = node.as(FunctionCallExprSyntax.self), let closure = call.calledExpression.as(ClosureExprSyntax.self),
           let literal = firstStringLiteral(in: Syntax(closure)) {
            return literal
        }
        if let call = node.as(FunctionCallExprSyntax.self), let callee = call.calledExpression.as(DeclReferenceExprSyntax.self),
           genericLibraryCalls.contains(callee.baseName.text),
           let argument = call.arguments.first(where: { withoutParentheses($0.expression).is(StringLiteralExprSyntax.self) }) {
            return argument.expression
        }
        if let array = node.as(ArrayExprSyntax.self),
           let element = array.elements.first(where: { withoutParentheses($0.expression).is(StringLiteralExprSyntax.self) }) {
            return element.expression
        }
        for child in node.children(viewMode: .sourceAccurate) {
            if let found = contextualStringLiteral(in: child) { return found }
        }
        return nil
    }

    func transformClosureLiteral(in syntax: ExprSyntax) -> ExprSyntax? {
        let bare = withoutParentheses(syntax)
        if let call = bare.as(FunctionCallExprSyntax.self) {
            return literalResultOfATransformClosure(call)
        }
        guard let sequence = bare.as(SequenceExprSyntax.self) else { return nil }
        let elements = Array(sequence.elements)
        guard elements.count == 3, elements[1].as(BinaryOperatorExprSyntax.self)?.operator.text == "??",
              let call = withoutParentheses(elements[0]).as(FunctionCallExprSyntax.self) else { return nil }
        return literalResultOfATransformClosure(call)
    }

    private func literalResultOfATransformClosure(_ call: FunctionCallExprSyntax) -> ExprSyntax? {
        guard let member = call.calledExpression.as(MemberAccessExprSyntax.self),
              transformMethodsTakingAResultClosure.contains(member.declName.baseName.text) else { return nil }
        let closures = [call.trailingClosure].compactMap { $0 } + call.arguments.compactMap { $0.expression.as(ClosureExprSyntax.self) }
        for closure in closures {
            guard let last = closure.statements.last?.item else { continue }
            let result = last.as(ReturnStmtSyntax.self)?.expression ?? last.as(ExprSyntax.self)
            if let result, (try? isLiteralOrNilResult(.leaf(result))) == true, let literal = firstStringLiteral(in: Syntax(withoutParentheses(result))) {
                return literal
            }
        }
        return nil
    }

    private func firstStringLiteral(in node: Syntax) -> ExprSyntax? {
        if let literal = node.as(StringLiteralExprSyntax.self) { return ExprSyntax(literal) }
        for child in node.children(viewMode: .sourceAccurate) {
            if let found = firstStringLiteral(in: child) { return found }
        }
        return nil
    }

    private func isLiteralOrNilResult(_ branch: FoldedExpr) throws -> Bool {
        switch branch {
        case .leaf(let syntax):
            let inner = withoutParentheses(syntax)
            if inner.is(StringLiteralExprSyntax.self) || inner.is(NilLiteralExprSyntax.self) { return true }
            guard let sequence = inner.as(SequenceExprSyntax.self), sequence.elements.contains(where: { $0.is(UnresolvedTernaryExprSyntax.self) }) else {
                return false
            }
            return try isLiteralOrNilResult(try fold(sequence))
        case .ternary(_, let then, let otherwise):
            return try isLiteralOrNilResult(.leaf(then)) && isLiteralOrNilResult(otherwise)
        default:
            return false
        }
    }

    private func isStringLiteralBranch(_ branch: FoldedExpr) throws -> Bool {
        switch branch {
        case .leaf(let syntax):
            let inner = withoutParentheses(syntax)
            if inner.is(StringLiteralExprSyntax.self) { return true }
            return try isStringLiteralChoice(inner)
        case .ternary(_, let then, let otherwise):
            return try isStringLiteralBranch(.leaf(then)) && isStringLiteralBranch(otherwise)
        default:
            return false
        }
    }

    func withoutParentheses(_ syntax: ExprSyntax) -> ExprSyntax {
        var inner = syntax
        while let tuple = inner.as(TupleExprSyntax.self), tuple.elements.count == 1, let only = tuple.elements.first, only.label == nil {
            inner = only.expression
        }
        return inner
    }

    func stringLiteralChoiceArgument(_ syntax: ExprSyntax, kind: ViewParameterKind, at: Int32) throws -> Expr {
        switch kind {
        case .localizedKey, .localizedResource:
            return try localizedChoice(.leaf(syntax), isResource: kind == .localizedResource, at: at)
        default:
            return try coerce(try expression(syntax, expected: .string), to: .string, syntax: syntax)
        }
    }

    private func localizedChoice(_ branch: FoldedExpr, isResource: Bool, at: Int32) throws -> Expr {
        switch branch {
        case .leaf(let syntax):
            let inner = withoutParentheses(syntax)
            if inner.is(StringLiteralExprSyntax.self) {
                return try localizedLiteral(inner, isResource: isResource, at: at)
            }
            guard let sequence = inner.as(SequenceExprSyntax.self) else {
                throw failure(.unsupportedSyntax, at: position(of: inner), item: "string argument \(text(of: inner))")
            }
            return try localizedChoice(try fold(sequence), isResource: isResource, at: at)
        case .ternary(let condition, let then, let otherwise):
            let test = try coerceResolved(try resolveFolded(condition, expected: .bool), to: .bool, at: condition.position(using: self))
            let first = try localizedChoice(.leaf(then), isResource: isResource, at: at)
            let second = try localizedChoice(otherwise, isResource: isResource, at: at)
            return Expr(.ternary(test, first, second), type: .view, position: at)
        default:
            throw failure(.unsupportedSyntax, at: branch.position(using: self), item: "string argument")
        }
    }

    private func localizedLiteral(_ literal: ExprSyntax, isResource: Bool, at: Int32) throws -> Expr {
        let type = isResource ? localizedResourceType : TypeRef.swiftUIValue("LocalizedStringKey")
        guard let value = try localizedStringValue(literal, expected: type) else {
            throw failure(.unsupportedSyntax, at: position(of: literal), item: "string argument \(text(of: literal))")
        }
        return Expr(value.kind, type: .view, position: value.position)
    }
}
