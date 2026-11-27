import EngineDiagnostics
import EngineIR
import SwiftSyntax

let formattedFieldAPI = -39

private let formattedFieldAlternative = "write TextField(\"Amount\", value: $amount, format: .number) with an Int, Double, Int? or Double? binding"

extension Resolver {
    private func isFormattedFieldValue(_ type: TypeRef) -> Bool {
        switch solver.shallow(type) {
        case .int, .double: true
        case .optional(let wrapped): [.int, .double].contains(solver.shallow(wrapped))
        default: false
        }
    }

    func isFormattedTextField(_ call: FunctionCallExprSyntax) -> Bool {
        call.arguments.contains { $0.label?.text == "format" }
    }

    func formattedTextField(_ call: FunctionCallExprSyntax, at: Int32) throws -> Expr {
        let arguments = Array(call.arguments)
        guard call.trailingClosure == nil, call.additionalTrailingClosures.isEmpty,
              arguments.map({ $0.label?.text }) == [nil, "value", "format"] else {
            let labels = arguments.map { "\($0.label?.text ?? "_"):" }.joined()
            throw failure(.unsupportedMember, at: at, item: "TextField(\(labels))", alternative: formattedFieldAlternative)
        }
        try requireFoundation("TextField(value:format:)", at: at)
        let titleSyntax = arguments[0].expression
        if isTextValueSyntax(titleSyntax) {
            throw failure(.unsupportedSyntax, at: position(of: titleSyntax), item: "TextField with a Text title", alternative: "pass a string as the title")
        }
        let style = try numberStyle(arguments[2].expression)
        let bounds = try fieldPrecisionBounds(style, arguments[2].expression)
        return try controlWithComputedBinding(call, at: at) {
            let binding = try expression(arguments[1].expression)
            let bound = solver.shallow(binding.type)
            guard case .stateBox(let value) = bound, isFormattedFieldValue(value) else {
                if solver.isPoisoned(bound) { throw ResolveAbort() }
                throw failure(
                    .unsupportedType,
                    at: position(of: arguments[1].expression),
                    item: "TextField value \(text(of: arguments[1].expression)) of type \(solver.describe(bound))",
                    alternative: formattedFieldAlternative
                )
            }
            let title = try titleText(titleSyntax, owner: "TextField", at: position(of: titleSyntax))
            guard case .view(let textAPI, let textArguments) = title.kind, let titleValue = textArguments.first ?? nil,
                  let selected = importedAPIs("Text.init").first(where: { $0.id == textAPI }) else {
                throw failure(.unsupportedSyntax, at: position(of: titleSyntax), item: "TextField title \(text(of: titleSyntax))", alternative: "pass a string literal or a String")
            }
            let isKey = selected.parameters.first?.kind == .localizedKey
            let integer = { (value: Int) in Expr(.integerLiteral(value, Double(value)), type: .int, position: at) }
            return Expr(
                .view(api: formattedFieldAPI, arguments: [
                    integer(isKey ? 1 : 0),
                    titleValue,
                    binding,
                    integer(style.kind.rawValue),
                    style.currencyCode ?? Expr(.stringLiteral(""), type: .string, position: at),
                    integer(style.precisionKind.rawValue),
                    integer(bounds.lower),
                    integer(bounds.upper),
                ]),
                type: .view,
                position: at
            )
        }
    }

    private func fieldPrecisionBounds(_ style: NumberStyle, _ syntax: ExprSyntax) throws -> (lower: Int, upper: Int) {
        let alternative = "a TextField's format takes .number, .percent or .currency(code:) with an optional .precision(.fractionLength(n)) or .precision(.fractionLength(a...b)) written with literals up to \(maximumFieldFractionLength)"
        let isPlain = style.grouping == .unset && style.sign == .unset && style.notation == .unset && style.replacedPrecisions.isEmpty
        switch style.precisionKind {
        case .automatic where isPlain:
            return (0, 0)
        case .fractionLength where isPlain, .fractionRange where isPlain:
            guard let bounds = style.literalBounds, bounds.lower >= 0, bounds.lower <= bounds.upper, bounds.upper <= maximumFieldFractionLength else { break }
            return style.precisionKind == .fractionLength ? (bounds.lower, bounds.lower) : bounds
        default:
            break
        }
        throw failure(.unsupportedMember, at: position(of: syntax), item: "TextField format \(text(of: syntax))", alternative: alternative)
    }
}
