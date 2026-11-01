import EngineDiagnostics
import EngineIR
import SwiftSyntax

extension Resolver {
    func resolvePattern(_ syntax: PatternSyntax, type: TypeRef, isBinding: Bool) throws -> Pattern {
        switch syntax.as(PatternSyntaxEnum.self) {
        case .wildcardPattern:
            return .wildcard
        case .identifierPattern(let node):
            return .binding(bindingVariable(node.identifier.text, type: type, isMutable: false))
        case .valueBindingPattern(let node):
            return try resolvePattern(node.pattern, type: type, isBinding: true)
        case .expressionPattern(let node):
            return try expressionPattern(node.expression, type: type, isBinding: isBinding)
        default:
            throw failure(.unsupportedSyntax, at: position(of: syntax), item: "pattern \(text(of: syntax))")
        }
    }

    private func bindingVariable(_ name: String, type: TypeRef, isMutable: Bool) -> Variable {
        if let existing = scope.variables[name], solver.unify(existing.type, type) {
            return existing
        }
        let variable = Variable(name: name, isMutable: isMutable, type: type, owner: currentFunction)
        scope.variables[name] = variable
        return variable
    }

    private func expressionPattern(_ syntax: ExprSyntax, type: TypeRef, isBinding: Bool) throws -> Pattern {
        switch syntax.as(ExprSyntaxEnum.self) {
        case .discardAssignmentExpr:
            return .wildcard
        case .patternExpr(let node):
            return try resolvePattern(node.pattern, type: type, isBinding: isBinding)
        case .declReferenceExpr(let node) where isBinding:
            return .binding(bindingVariable(node.baseName.text, type: type, isMutable: false))
        case .memberAccessExpr(let node):
            if let casePattern = try enumCasePattern(node, arguments: nil, type: type, isBinding: isBinding) {
                return casePattern
            }
        case .functionCallExpr(let node):
            if let member = node.calledExpression.as(MemberAccessExprSyntax.self),
               let casePattern = try enumCasePattern(member, arguments: node.arguments, type: type, isBinding: isBinding) {
                return casePattern
            }
        case .sequenceExpr:
            if let range = try rangeBounds(syntax) {
                let lower = try coerce(range.lower, to: type, syntax: syntax)
                let upper = try coerce(range.upper, to: type, syntax: syntax)
                if solver.shallow(type) != .int {
                    throw failure(.unsupportedType, at: position(of: syntax), item: "range pattern on \(solver.describe(type))")
                }
                return .range(lower: lower, upper: upper, inclusive: range.inclusive)
            }
        default:
            break
        }
        let value = try coerce(try expression(syntax, expected: type), to: type, syntax: syntax)
        switch solver.shallow(type) {
        case .int, .double, .bool, .string:
            return .value(value)
        default:
            throw failure(.unsupportedType, at: position(of: syntax), item: "expression pattern on \(solver.describe(type))")
        }
    }

    private func enumCasePattern(
        _ node: MemberAccessExprSyntax,
        arguments: LabeledExprListSyntax?,
        type: TypeRef,
        isBinding: Bool
    ) throws -> Pattern? {
        guard case .enumeration(let enumeration) = solver.shallow(type) else { return nil }
        let at = position(of: node.declName)
        let name = node.declName.baseName.text
        if let base = node.base?.as(DeclReferenceExprSyntax.self), base.baseName.text != enumeration.name {
            throw failure(.typeMismatch, at: at, item: "pattern \(base.baseName.text).\(name) does not match \(enumeration.name)")
        }
        guard let enumCase = enumeration.cases.first(where: { $0.name == name }) else {
            throw failure(.unknownName, at: at, item: "\(enumeration.name).\(name)")
        }
        guard let arguments else {
            let payload = enumCase.payload.map { _ in Pattern.wildcard }
            return .enumCase(enumCase.index, payload)
        }
        guard arguments.count == enumCase.payload.count else {
            throw failure(.wrongArguments, at: at, item: "\(enumeration.name).\(name) has \(enumCase.payload.count) associated values")
        }
        var payload: [Pattern] = []
        for (argument, field) in zip(arguments, enumCase.payload) {
            payload.append(try expressionPattern(argument.expression, type: field.type, isBinding: isBinding))
        }
        return .enumCase(enumCase.index, payload)
    }
}
