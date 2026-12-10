import Foundation
import EngineDiagnostics
import EngineIR
import SwiftSyntax

private let genericLibraryCalls: Set<String> = ["Array", "Optional", "max", "min"]

private let stringForcingMembers: Set<String> = ["joined", "uppercased", "lowercased", "capitalized", "count", "isEmpty"]
private let comparableForcingMethods: Set<String> = ["sorted", "min", "max"]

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
        unforcedClosureLiteral(in: Syntax(syntax), root: Syntax(syntax))
    }

    private func unforcedClosureLiteral(in node: Syntax, root: Syntax) -> ExprSyntax? {
        if let closure = node.as(ClosureExprSyntax.self), closure.signature?.returnClause == nil,
           let literal = literalInResult(of: closure), !isForcedToString(from: node, upTo: root) {
            return literal
        }
        for child in node.children(viewMode: .sourceAccurate) {
            if let found = unforcedClosureLiteral(in: child, root: root) { return found }
        }
        return nil
    }

    private func literalInResult(of closure: ClosureExprSyntax) -> ExprSyntax? {
        resultExpression(of: closure.statements).flatMap(literalBranch)
    }

    private func resultExpression(of statements: CodeBlockItemListSyntax) -> ExprSyntax? {
        guard let last = statements.last?.item else { return nil }
        if let returned = last.as(ReturnStmtSyntax.self) { return returned.expression }
        if let statement = last.as(ExpressionStmtSyntax.self) { return statement.expression }
        return last.as(ExprSyntax.self)
    }

    private func literalBranch(_ syntax: ExprSyntax) -> ExprSyntax? {
        let inner = withoutParentheses(syntax)
        if inner.is(StringLiteralExprSyntax.self) { return inner }
        if let sequence = inner.as(SequenceExprSyntax.self), let folded = try? fold(sequence) {
            return literalBranch(folded)
        }
        if let ternary = inner.as(TernaryExprSyntax.self) {
            return literalBranch(ternary.thenExpression) ?? literalBranch(ternary.elseExpression)
        }
        if let ifExpression = inner.as(IfExprSyntax.self) {
            if let found = resultExpression(of: ifExpression.body.statements).flatMap(literalBranch) { return found }
            switch ifExpression.elseBody {
            case .ifExpr(let nested)?: return literalBranch(ExprSyntax(nested))
            case .codeBlock(let block)?: return resultExpression(of: block.statements).flatMap(literalBranch)
            case nil: return nil
            }
        }
        if let switchExpression = inner.as(SwitchExprSyntax.self) {
            for item in switchExpression.cases {
                if let switchCase = item.as(SwitchCaseSyntax.self), let found = resultExpression(of: switchCase.statements).flatMap(literalBranch) {
                    return found
                }
            }
        }
        return nil
    }

    private func literalBranch(_ folded: FoldedExpr) -> ExprSyntax? {
        switch folded {
        case .leaf(let syntax): literalBranch(syntax)
        case .binary("??", let left, let right, _): literalBranch(left) ?? literalBranch(right)
        case .ternary(_, let then, let otherwise): literalBranch(then) ?? literalBranch(otherwise)
        default: nil
        }
    }

    private func isForcedToString(from start: Syntax, upTo root: Syntax) -> Bool {
        var child = start
        while child.id != root.id, let parent = child.parent {
            if forcesString(parent, from: child) { return true }
            child = parent
        }
        return false
    }

    private func forcesString(_ parent: Syntax, from child: Syntax) -> Bool {
        if let member = parent.as(MemberAccessExprSyntax.self), member.base?.id == child.id {
            let name = member.declName.baseName.text
            if stringForcingMembers.contains(name) { return true }
            guard comparableForcingMethods.contains(name), let call = parent.parent?.as(FunctionCallExprSyntax.self) else { return false }
            return call.arguments.isEmpty && call.trailingClosure == nil
        }
        if let sequence = parent.as(SequenceExprSyntax.self) {
            return sequence.elements.contains { $0.as(BinaryOperatorExprSyntax.self)?.operator.text == "+" }
        }
        if let argument = parent.as(LabeledExprSyntax.self), let list = argument.parent?.as(LabeledExprListSyntax.self),
           let call = list.parent?.as(FunctionCallExprSyntax.self), let callee = call.calledExpression.as(DeclReferenceExprSyntax.self) {
            let name = callee.baseName.text
            if name == "String", lookup(name) == nil, nominalType(named: name) == nil { return true }
            guard lookup(name) == nil, let overloads = visibleGlobalFunctions(name), !overloads.isEmpty,
                  let index = list.firstIndex(where: { $0.id == argument.id }).map({ list.distance(from: list.startIndex, to: $0) }) else {
                return false
            }
            return overloads.allSatisfy { function in
                function.parameters.indices.contains(index) && isStringOrStrings(function.parameters[index].variable.type)
            }
        }
        return false
    }

    private func isStringOrStrings(_ type: TypeRef) -> Bool {
        switch solver.shallow(type) {
        case .string: true
        case .array(let element): solver.shallow(element) == .string
        default: false
        }
    }

    private func firstStringLiteral(in node: Syntax) -> ExprSyntax? {
        if let literal = node.as(StringLiteralExprSyntax.self) { return ExprSyntax(literal) }
        for child in node.children(viewMode: .sourceAccurate) {
            if let found = firstStringLiteral(in: child) { return found }
        }
        return nil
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
