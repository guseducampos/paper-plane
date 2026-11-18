import EngineDiagnostics
import EngineIR
import SwiftSyntax

let pageIndexStyleAPI = -72
let pageIndexBackgroundModes = ["automatic", "always", "interactive", "never"]

extension Resolver {
    func pageIndexStyle(receiver base: Expr, call: FunctionCallExprSyntax, at: Int32) throws -> Expr? {
        guard call.trailingClosure == nil, call.arguments.count == 1, let argument = call.arguments.first, argument.label == nil,
              let page = argument.expression.as(FunctionCallExprSyntax.self),
              let member = page.calledExpression.as(MemberAccessExprSyntax.self), member.base == nil,
              member.declName.baseName.text == "page" else { return nil }
        let alternative = "write .indexViewStyle(.page(backgroundDisplayMode: .always)) with one of \(pageIndexBackgroundModes.map { ".\($0)" }.joined(separator: ", "))"
        if platform == .macOS {
            throw unavailableOnPlatform("indexViewStyle(\(text(of: argument.expression)))", alternative: "leave it out; macOS draws no page index", at: at)
        }
        guard page.trailingClosure == nil, page.arguments.count == 1, let mode = page.arguments.first,
              mode.label?.text == "backgroundDisplayMode", let modeMember = mode.expression.as(MemberAccessExprSyntax.self),
              modeMember.base == nil || modeMember.base.map({ text(of: $0) == "PageIndexViewStyle.BackgroundDisplayMode" }) == true,
              let index = pageIndexBackgroundModes.firstIndex(of: modeMember.declName.baseName.text) else {
            throw failure(.unsupportedMember, at: position(of: page), item: "page index style \(text(of: page))", alternative: alternative)
        }
        let modeValue = Expr(.integerLiteral(index, Double(index)), type: .int, position: at)
        return Expr(.view(api: pageIndexStyleAPI, arguments: [base, modeValue]), type: .view, position: at)
    }
}
