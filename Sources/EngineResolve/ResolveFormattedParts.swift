import EngineBytecode
import EngineDiagnostics
import EngineIR
import SwiftSyntax

private let formattedPartAPIs: Set<Int> = [formattedTextPartAPI, formattedNumberPartViewAPI, formattedDatePartViewAPI, dateStylePartViewAPI]
private let dateFormatInTextAlternative = "write \\(date, format: .dateTime.month().day()), \\(date, style: .date), or interpolate date.formatted(...) as a String"

extension Resolver {
    func isFormattedPart(_ part: Expr) -> Bool {
        switch part.kind {
        case .view(let api, _):
            return formattedPartAPIs.contains(api)
        case .viewStatements(let statements, _):
            guard case .assign(_, let value, _)? = statements.last else { return false }
            return isFormattedPart(value)
        default:
            return false
        }
    }

    func formatStylePart(_ interpolation: ExpressionSegmentSyntax, value valueSyntax: ExprSyntax, format: ExprSyntax) throws -> Expr {
        let at = position(of: interpolation)
        try requireFoundation("format: in an interpolation", at: at)
        let start = solver.variableCount
        let value = try expression(valueSyntax)
        solver.applyLiteralDefaults(from: start)
        if solver.isPoisoned(value.type) { throw ResolveAbort() }
        switch solver.shallow(value.type) {
        case .int, .double:
            let style = try numberStyle(format)
            return numberFormatting(value, style, at: at) { arguments in
                Expr(.view(api: formattedNumberPartViewAPI, arguments: arguments), type: .view, position: at)
            }
        case .date:
            let codes = try dateFieldCodesInText(format)
            let arguments = [value] + codes.map { integerConstant($0, at: at) }
            return Expr(.view(api: formattedDatePartViewAPI, arguments: arguments), type: .view, position: at)
        default:
            throw failure(.typeMismatch, at: position(of: valueSyntax), item: "format: on \(solver.describe(value.type)) in an interpolation", alternative: "format an Int, a Double or a Date")
        }
    }

    private func dateFieldCodesInText(_ format: ExprSyntax) throws -> [Int] {
        var root = format
        while let call = root.as(FunctionCallExprSyntax.self), let member = call.calledExpression.as(MemberAccessExprSyntax.self), let base = member.base {
            root = base
        }
        let rootName = root.as(MemberAccessExprSyntax.self)?.declName.baseName.text
            ?? root.as(FunctionCallExprSyntax.self)?.calledExpression.as(MemberAccessExprSyntax.self)?.declName.baseName.text
        guard rootName == "dateTime" else {
            throw failure(.unsupportedMember, at: position(of: format), item: "date format \(text(of: format)) in an interpolation", alternative: dateFormatInTextAlternative)
        }
        return try dateTimeCodes(format)
    }

    func dateStylePart(_ interpolation: ExpressionSegmentSyntax, value valueSyntax: ExprSyntax, style: ExprSyntax) throws -> Expr {
        let at = position(of: interpolation)
        try requireFoundation("style: in an interpolation", at: at)
        let date = try coerce(try expression(valueSyntax, expected: .date), to: .date, syntax: valueSyntax)
        guard let member = style.as(MemberAccessExprSyntax.self), member.declName.argumentNames == nil,
              member.base == nil || member.base.map({ text(of: $0) }) == "Text.DateStyle",
              let index = dateTextStyles.firstIndex(of: member.declName.baseName.text) else {
            throw failure(.unsupportedSyntax, at: position(of: style), item: "Text date style \(text(of: style))", alternative: "write .time, .date, .relative, .offset or .timer directly")
        }
        return Expr(.view(api: dateStylePartViewAPI, arguments: [date, integerConstant(index, at: at)]), type: .view, position: at)
    }
}

extension Resolver {
    func interpolationArgumentsFailure(_ interpolation: ExpressionSegmentSyntax) -> ResolveAbort {
        let labels = interpolation.expressions.compactMap { $0.label?.text }
        let formatsAValue = labels.contains("format") || labels.contains("specifier") || labels.contains("style")
        return failure(
            .unsupportedSyntax,
            at: position(of: interpolation),
            item: "interpolation arguments",
            alternative: formatsAValue ? "a String interpolation takes one value: interpolate value.formatted(...), or pass the literal straight to Text, whose interpolation takes format:, style: and specifier:" : nil
        )
    }
}
