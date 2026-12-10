import EngineDiagnostics
import EngineIR
import SwiftSyntax

extension Resolver {
    func readsGlobalOutsideItsType(_ pending: PendingFieldDefault) -> Bool {
        let table = members[ObjectIdentifier(pending.owner)]
        return pending.value.tokens(viewMode: .sourceAccurate).contains { token in
            guard case .identifier(let name) = token.tokenKind, topLevelVariableNames.contains(name) else { return false }
            let isMember = pending.owner.fields.contains { $0.name == name } || table?.staticProperties[name] != nil
                || table?.computed[name] != nil || table?.methods[name] != nil || table?.staticMethods[name] != nil
            return !isMember
        }
    }

    func inferTypeOfGlobalDefault(_ pending: PendingFieldDefault) -> Bool {
        let at = position(of: pending.value)
        if let type = literalType(of: pending.value) {
            return unifyGlobalDefault(pending, type, at: at)
        }
        guard let reference = pending.value.as(DeclReferenceExprSyntax.self), reference.argumentNames == nil,
              let binding = topLevelBindings[reference.baseName.text], let type = declaredGlobalType(binding) else {
            report(
                .unsupportedSyntax,
                at: at,
                item: "stored property \(pending.field.name) without a type whose default reads a global",
                alternative: "write its type, as in \(pending.field.name): Type = \(text(of: pending.value))"
            )
            poisonIfUnresolvedField(pending.field.type)
            return false
        }
        return unifyGlobalDefault(pending, type, at: at)
    }

    private func unifyGlobalDefault(_ pending: PendingFieldDefault, _ type: TypeRef, at: Int32) -> Bool {
        var stored = pending.field.type
        if case .stateBox(let value) = stored { stored = value }
        guard solver.unify(stored, type) else {
            report(.typeMismatch, at: at, item: "default value of \(pending.field.name)")
            return false
        }
        return true
    }

    private func declaredGlobalType(_ binding: PatternBindingSyntax) -> TypeRef? {
        if let annotation = binding.typeAnnotation?.type {
            return try? resolveType(annotation)
        }
        return binding.initializer.flatMap { literalType(of: $0.value) }
    }

    private func literalType(of syntax: ExprSyntax) -> TypeRef? {
        if syntax.is(StringLiteralExprSyntax.self) { return .string }
        if syntax.is(IntegerLiteralExprSyntax.self) { return .int }
        if syntax.is(FloatLiteralExprSyntax.self) { return .double }
        if syntax.is(BooleanLiteralExprSyntax.self) { return .bool }
        if let array = syntax.as(ArrayExprSyntax.self), let first = array.elements.first {
            let element = literalType(of: first.expression)
            guard let element, array.elements.allSatisfy({ literalType(of: $0.expression) == element }) else { return nil }
            return .array(element)
        }
        if let call = syntax.as(FunctionCallExprSyntax.self), let callee = call.calledExpression.as(DeclReferenceExprSyntax.self),
           callee.argumentNames == nil, let structure = structNamed(callee.baseName.text) {
            return .structure(structure)
        }
        return nil
    }

    private func poisonIfUnresolvedField(_ type: TypeRef) {
        var stored = type
        if case .stateBox(let value) = stored { stored = value }
        if case .variable = solver.shallow(stored) {
            _ = solver.unify(stored, solver.freshPoison())
        }
    }
}
