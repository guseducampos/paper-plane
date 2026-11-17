import EngineDiagnostics
import EngineIR
import SwiftSyntax

let contentUnavailableSearchAPI = -47

private let titleAndImageAlternative = "write ContentUnavailableView(\"No Items\", systemImage: \"tray\", description: Text(\"Add one to start\"))"

extension Resolver {
    func contentUnavailableView(_ call: FunctionCallExprSyntax, candidates: [ViewAPI], at: Int32) throws -> Expr {
        let arguments = Array(call.arguments)
        guard call.additionalTrailingClosures.isEmpty, (2...3).contains(arguments.count), arguments[0].label == nil,
              let imageLabel = arguments[1].label?.text, imageLabel == "systemImage" || imageLabel == "image",
              arguments.count == 2 || arguments[2].label?.text == "description" else {
            throw failure(.wrongArguments, at: at, item: "ContentUnavailableView arguments", alternative: titleAndImageAlternative)
        }
        guard let builder = candidates.first(where: { $0.isCallable && $0.parameters.map(\.kind) == [.viewBuilder, .viewBuilder, .viewBuilder] }) else {
            throw failure(.unsupportedType, at: at, item: "view ContentUnavailableView")
        }
        let label = try contentUnavailableLabel(title: arguments[0].expression, image: arguments[1].expression, imageLabel: imageLabel, at: at)
        let description = try arguments.count == 3 ? [contentUnavailableDescription(arguments[2].expression)] : []
        return Expr(
            .view(api: builder.id, arguments: [childrenList([label], at: at), childrenList(description, at: at), childrenList([], at: at)]),
            type: .view,
            position: at
        )
    }

    private func contentUnavailableLabel(title: ExprSyntax, image: ExprSyntax, imageLabel: String, at: Int32) throws -> Expr {
        let values = [
            ViewCallArgument(label: nil, syntax: title, value: try classify(title, hasLocalizedOverload: true, takesRange: false)),
            ViewCallArgument(label: imageLabel, syntax: image, value: try classify(image, hasLocalizedOverload: false, takesRange: false)),
        ]
        let candidates = importedAPIs("Label.init").filter { api in
            api.isCallable && api.parameters.count == 2 && api.parameters[0].label == nil && api.parameters[1].label == imageLabel
        }
        let api = try select(candidates, values, item: "ContentUnavailableView title and image", at: at)
        return try view(api, receiver: nil, values, at: at)
    }

    private func contentUnavailableDescription(_ syntax: ExprSyntax) throws -> Expr {
        if syntax.is(NilLiteralExprSyntax.self) {
            throw failure(.unsupportedSyntax, at: position(of: syntax), item: "description: nil", alternative: "leave the description out")
        }
        let description = try viewExpression(syntax)
        guard description.concreteType == textValueType else {
            throw failure(.typeMismatch, at: position(of: syntax), item: "description \(text(of: syntax)), which is not a Text", alternative: "pass a Text, such as Text(\"Add one to start\")")
        }
        return description.expression
    }

    func contentUnavailableSearch(_ syntax: ExprSyntax, at: Int32) throws -> Expr? {
        let member: MemberAccessExprSyntax
        var call: FunctionCallExprSyntax?
        if let found = syntax.as(MemberAccessExprSyntax.self) {
            member = found
        } else if let found = syntax.as(FunctionCallExprSyntax.self), let called = found.calledExpression.as(MemberAccessExprSyntax.self) {
            member = called
            call = found
        } else {
            return nil
        }
        guard member.declName.baseName.text == "search", let base = member.base?.as(DeclReferenceExprSyntax.self),
              base.baseName.text == "ContentUnavailableView", isUnshadowedTypeName("ContentUnavailableView") else { return nil }
        let builders = importedAPIs("ContentUnavailableView.init")
        if !builders.isEmpty, builders.allSatisfy({ $0.availability.version(on: platform) == nil }) {
            throw unavailableOnPlatform("ContentUnavailableView.search", alternative: "use a view that \(platform.rawValue) has", at: at)
        }
        guard let call else {
            return Expr(.view(api: contentUnavailableSearchAPI, arguments: [nil]), type: .view, position: at)
        }
        let arguments = Array(call.arguments)
        guard call.trailingClosure == nil, arguments.count == 1, arguments[0].label?.text == "text" else {
            throw failure(.wrongArguments, at: at, item: "ContentUnavailableView.search arguments", alternative: "write ContentUnavailableView.search or ContentUnavailableView.search(text: query)")
        }
        let text = try coerce(try expression(arguments[0].expression, expected: .string), to: .string, syntax: arguments[0].expression)
        return Expr(.view(api: contentUnavailableSearchAPI, arguments: [text]), type: .view, position: at)
    }
}
