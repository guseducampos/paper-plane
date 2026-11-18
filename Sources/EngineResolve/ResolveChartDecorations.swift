import EngineDiagnostics
import EngineIR
import SwiftSyntax

let chartDecorationAPI = -67
let chartDecorationNames: [String: Int] = ["chartBackground": 0, "chartOverlay": 1]

extension Resolver {
    func chartDecoration(receiver base: Expr, call: FunctionCallExprSyntax, name: String, side: Int, at: Int32) throws -> Expr {
        let alternative = "write .\(name) { _ in Text(\"Label\") }"
        guard call.arguments.isEmpty, call.additionalTrailingClosures.isEmpty, let content = call.trailingClosure else {
            throw failure(.unsupportedMember, at: at, item: "arguments of \(name)", alternative: alternative)
        }
        guard let signature = content.signature, signature.attributes.isEmpty, signature.capture == nil,
              signature.effectSpecifiers == nil, signature.returnClause == nil,
              case .simpleInput(let names)? = signature.parameterClause, names.count == 1, let only = names.first else {
            throw failure(.unsupportedMember, at: position(of: content), item: "\(name) content without a parameter", alternative: alternative)
        }
        guard only.name.tokenKind == .wildcard else {
            throw failure(.unsupportedMember, at: position(of: only), item: "the ChartProxy of \(name)", alternative: alternative)
        }
        let children = try viewBuilderChildren(content.statements)
        let sideValue = Expr(.integerLiteral(side, Double(side)), type: .int, position: at)
        return Expr(.view(api: chartDecorationAPI, arguments: [base, sideValue, childrenList(children, at: at)]), type: .view, position: at)
    }
}
