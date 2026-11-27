import EngineDiagnostics
import EngineIR
import SwiftSyntax

private let animatedBindingAlternative = "pass $name.animation() or $name.animation(.easeInOut) straight to a control's binding"

extension Resolver {
    func animatedBindingSyntax(_ syntax: ExprSyntax) -> (base: ExprSyntax, animation: ExprSyntax?)? {
        guard importsSwiftUI, let call = syntax.as(FunctionCallExprSyntax.self), call.trailingClosure == nil,
              let member = call.calledExpression.as(MemberAccessExprSyntax.self), member.declName.baseName.text == "animation",
              member.declName.argumentNames == nil, let base = member.base, isProjectedBinding(base),
              call.arguments.count <= 1, call.arguments.first?.label == nil else {
            return nil
        }
        return (base, call.arguments.first?.expression)
    }

    private func isProjectedBinding(_ syntax: ExprSyntax) -> Bool {
        if let reference = syntax.as(DeclReferenceExprSyntax.self) {
            return reference.baseName.text.hasPrefix("$")
        }
        if let member = syntax.as(MemberAccessExprSyntax.self), let base = member.base {
            return isProjectedBinding(base)
        }
        if let subscripted = syntax.as(SubscriptCallExprSyntax.self) {
            return isProjectedBinding(subscripted.calledExpression)
        }
        return false
    }

    func controlWithAnimatedBinding(_ call: FunctionCallExprSyntax, at: Int32, resolve: () throws -> Expr) throws -> Expr {
        let animated = call.arguments.compactMap { argument in animatedBindingSyntax(argument.expression).map { (argument.expression, $0) } }
        guard let (syntax, parts) = animated.first else { return try resolve() }
        if animated.count > 1 {
            throw failure(.unsupportedSyntax, at: position(of: animated[1].0), item: "two animated bindings in one view", alternative: animatedBindingAlternative)
        }
        let bindingAt = position(of: syntax)
        let binding = try expression(parts.base)
        guard case .stateBox = solver.shallow(binding.type) else {
            throw failure(.unsupportedMember, at: bindingAt, item: "animation on \(text(of: parts.base))", alternative: animatedBindingAlternative)
        }
        let request: Expr
        if let animationSyntax = parts.animation {
            if let animation = try optionalAnimation(animationSyntax) {
                request = library(.requestAnimation, [animation], .void, at: bindingAt)
            } else {
                request = library(.requestPlainTransaction, [], .void, at: bindingAt)
            }
        } else {
            request = library(.requestAnimation, [try defaultBindingAnimation(at: bindingAt)], .void, at: bindingAt)
        }
        computedBindingSubstitutes[syntax.id] = { binding }
        defer { computedBindingSubstitutes[syntax.id] = nil }
        let control = try resolve()
        guard case .view(_, let arguments) = control.kind, let index = arguments.firstIndex(where: { $0 === binding }) else {
            throw failure(.unsupportedSyntax, at: bindingAt, item: "an animated binding in this view", alternative: animatedBindingAlternative)
        }
        let animate = FunctionDecl(name: "animateBinding", position: bindingAt)
        animate.parent = currentFunction
        animate.result = .void
        animate.body = [.expression(request)]
        allFunctions.append(animate)
        let commit = Expr(.closure(animate), type: animate.functionType, position: bindingAt)
        let argumentIndex = Expr(.integerLiteral(index, Double(index)), type: .int, position: at)
        let commitsBeforeTheWrite = Expr(.boolLiteral(true), type: .bool, position: at)
        return Expr(.view(api: computedBindingAPI, arguments: [control, commit, argumentIndex, commitsBeforeTheWrite]), type: .view, position: at)
    }
}
