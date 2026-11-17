import EngineDiagnostics
import EngineIR
import SwiftSyntax

let linkAPI = -48
private let linkAlternative = "write Link(\"Title\", destination: url) or Link(destination: url) { Label(\"Open\", systemImage: \"safari\") }"

extension Resolver {
    func linkView(_ call: FunctionCallExprSyntax, at: Int32) throws -> Expr {
        guard foundationNetwork != nil else {
            throw failure(.unknownName, at: at, item: "Link", alternative: "import SwiftUI")
        }
        var arguments = Array(call.arguments)
        var labelViews: [Expr]?
        if let first = arguments.first, first.label == nil {
            if isTextValueSyntax(first.expression) {
                throw failure(.unsupportedSyntax, at: position(of: first.expression), item: "Link with a Text title", alternative: linkAlternative)
            }
            labelViews = [try titleText(first.expression, owner: "Link", at: position(of: first.expression))]
            arguments.removeFirst()
        }
        guard arguments.first?.label?.text == "destination", let destination = arguments.first?.expression else {
            throw failure(.wrongArguments, at: at, item: "Link arguments", alternative: linkAlternative)
        }
        arguments.removeFirst()
        if let label = arguments.first, label.label?.text == "label", let closure = label.expression.as(ClosureExprSyntax.self),
           labelViews == nil, call.trailingClosure == nil, arguments.count == 1 {
            labelViews = try linkLabel(closure)
            arguments.removeFirst()
        }
        if let closure = call.trailingClosure {
            guard labelViews == nil, call.additionalTrailingClosures.isEmpty else {
                throw failure(.unsupportedSyntax, at: position(of: closure), item: "Link label", alternative: linkAlternative)
            }
            labelViews = try linkLabel(closure)
        }
        guard arguments.isEmpty, let labelViews else {
            throw failure(.wrongArguments, at: at, item: "Link arguments", alternative: linkAlternative)
        }
        let urlType = TypeRef.structure(network.url)
        let url = try coerce(try expression(destination, expected: urlType), to: urlType, syntax: destination)
        let address = Expr(.field(url, 0), type: .string, position: at)
        return Expr(.view(api: linkAPI, arguments: [childrenList(labelViews, at: at), address]), type: .view, position: at)
    }

    private func linkLabel(_ closure: ClosureExprSyntax) throws -> [Expr] {
        guard closure.signature == nil else {
            throw failure(.unsupportedSyntax, at: position(of: closure), item: "Link label with parameters", alternative: linkAlternative)
        }
        return try viewBuilderChildren(closure.statements)
    }
}
