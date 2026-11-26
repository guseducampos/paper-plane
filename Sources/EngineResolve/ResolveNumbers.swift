import EngineDiagnostics
import EngineIR
import SwiftSyntax

enum RoundingRule: Int, CaseIterable {
    case toNearestOrAwayFromZero, toNearestOrEven, up, down, towardZero, awayFromZero
}

private let roundingRules: [String: Int] = Dictionary(uniqueKeysWithValues: RoundingRule.allCases.map { ("\($0)", $0.rawValue) })
private let maximumFractionLength = 15
private let supportedStyles = "use .number, .number.notation(.compactName), .percent or .currency(code:), optionally with .precision(.fractionLength(...))"

struct NumberStyle {
    var kind = 0
    var currencyCode: Expr?
    var precision = 0
    var minimum = 0
    var maximum = 0
}

extension Resolver {
    func numberMember(_ name: String, base: Expr, at: Int32) throws -> Expr {
        let type = solver.shallow(base.type)
        switch (type, name) {
        case (.double, "isNaN"): return library(.isNaN, [base], .bool, at: at)
        case (.double, "isFinite"): return library(.isFinite, [base], .bool, at: at)
        case (.double, "isInfinite"): return library(.isInfinite, [base], .bool, at: at)
        case (.double, "magnitude"): return Expr(.builtin(.absolute, [base]), type: .double, position: at)
        case (.int, "magnitude"):
            throw failure(.unsupportedType, at: at, item: "Int.magnitude, which is a UInt", alternative: "use abs(value)")
        default:
            throw failure(.unsupportedMember, at: at, item: "\(solver.describe(type)).\(name)")
        }
    }

    func numberMethod(_ name: String, base: Expr, _ callArguments: CallArguments, at: Int32) throws -> Expr {
        let type = solver.shallow(base.type)
        switch (type, name) {
        case (.double, "rounded"):
            return library(.rounded, [base, try roundingRule(callArguments, at: at)], .double, at: at)
        case (.double, "truncatingRemainder"):
            guard callArguments.items.count == 1, let argument = callArguments.items.first, argument.label == "dividingBy" else {
                throw failure(.wrongArguments, at: at, item: "truncatingRemainder takes dividingBy: a Double")
            }
            let divisor = try coerce(try expression(argument.value, expected: .double), to: .double, syntax: argument.value)
            return library(.truncatingRemainder, [base, divisor], .double, at: at)
        case (.double, "squareRoot"):
            try noArguments(callArguments, name: name, at: at)
            return library(.squareRoot, [base], .double, at: at)
        case (.int, "isMultiple"):
            guard callArguments.items.count == 1, let argument = callArguments.items.first, argument.label == "of" else {
                throw failure(.wrongArguments, at: at, item: "isMultiple takes of: an Int")
            }
            let divisor = try coerce(try expression(argument.value, expected: .int), to: .int, syntax: argument.value)
            return library(.isMultiple, [base, divisor], .bool, at: at)
        case (_, "formatted"):
            try requireFoundation("\(solver.describe(type)).formatted", at: at)
            if let extra = callArguments.items.first(where: { $0.label != nil }) {
                throw failure(.unsupportedMember, at: extra.position, item: "formatted(\(extra.label ?? "_"):)", alternative: supportedStyles)
            }
            guard callArguments.items.count <= 1 else {
                throw failure(.wrongArguments, at: at, item: "formatted takes one format style")
            }
            let style = try callArguments.items.first.map { try numberStyle($0.value) } ?? NumberStyle()
            return formattedNumber(base, style, at: at)
        default:
            throw failure(.unsupportedMember, at: at, item: "\(solver.describe(type)).\(name)")
        }
    }

    private func roundingRule(_ callArguments: CallArguments, at: Int32) throws -> Expr {
        guard let argument = callArguments.items.first else {
            return integerConstant(0, at: at)
        }
        guard callArguments.items.count == 1, argument.label == nil, let member = argument.value.as(MemberAccessExprSyntax.self),
              member.base == nil || member.base?.as(DeclReferenceExprSyntax.self)?.baseName.text == "FloatingPointRoundingRule",
              let code = roundingRules[member.declName.baseName.text] else {
            throw failure(.unsupportedMember, at: at, item: "rounded(\(callArguments.items.map { text(of: $0.value) }.joined(separator: ", ")))", alternative: "write a rule such as .up, .down, .toNearestOrEven or .towardZero")
        }
        return integerConstant(code, at: at)
    }

    func formattedNumber(_ value: Expr, _ style: NumberStyle, at: Int32) -> Expr {
        let function: LibraryFunction = solver.shallow(value.type) == .int ? .formatInteger : .formatDouble
        let arguments = [
            value,
            integerConstant(style.kind, at: at),
            style.currencyCode ?? Expr(.stringLiteral(""), type: .string, position: at),
            integerConstant(style.precision, at: at),
            integerConstant(style.minimum, at: at),
            integerConstant(style.maximum, at: at),
        ]
        return library(function, arguments, .string, at: at)
    }

    func numberStyle(_ syntax: ExprSyntax) throws -> NumberStyle {
        let at = position(of: syntax)
        if let member = syntax.as(MemberAccessExprSyntax.self), member.base == nil, member.declName.argumentNames == nil {
            switch member.declName.baseName.text {
            case "number": return NumberStyle(kind: 0)
            case "percent": return NumberStyle(kind: 1)
            default: break
            }
        }
        if let call = syntax.as(FunctionCallExprSyntax.self), call.trailingClosure == nil,
           let callee = call.calledExpression.as(MemberAccessExprSyntax.self), callee.declName.argumentNames == nil {
            let name = callee.declName.baseName.text
            if callee.base == nil, name == "currency" {
                return NumberStyle(kind: 2, currencyCode: try currencyCode(call, at: at))
            }
            if let base = callee.base, name == "notation", call.arguments.count == 1, let argument = call.arguments.first, argument.label == nil,
               let notation = argument.expression.as(MemberAccessExprSyntax.self), notation.base == nil, notation.declName.baseName.text == "compactName" {
                var style = try numberStyle(base)
                guard style.kind == 0 else {
                    throw failure(.unsupportedMember, at: at, item: "format style \(text(of: syntax))", alternative: supportedStyles)
                }
                style.kind = 3
                return style
            }
            if let base = callee.base, name == "precision" {
                var style = try numberStyle(base)
                try applyPrecision(call, to: &style, at: at)
                return style
            }
        }
        throw failure(.unsupportedMember, at: at, item: "format style \(text(of: syntax))", alternative: supportedStyles)
    }

    private func currencyCode(_ call: FunctionCallExprSyntax, at: Int32) throws -> Expr {
        let alternative = "write .currency(code: \"USD\") with three letters A to Z, or a String holding them"
        guard call.arguments.count == 1, let argument = call.arguments.first, argument.label?.text == "code" else {
            throw failure(.unsupportedMember, at: at, item: "currency style \(text(of: call))", alternative: alternative)
        }
        let codeAt = position(of: argument.expression)
        if let literal = argument.expression.as(StringLiteralExprSyntax.self), let code = literal.representedLiteralValue {
            guard code.unicodeScalars.count == 3, code.unicodeScalars.allSatisfy({ ("A"..."Z").contains($0) }) else {
                throw failure(.unsupportedMember, at: at, item: "currency style \(text(of: call))", alternative: alternative)
            }
            return Expr(.stringLiteral(code), type: .string, position: codeAt)
        }
        let code = try coerce(try expression(argument.expression, expected: .string), to: .string, syntax: argument.expression)
        return library(.checkCurrencyCode, [code], .string, at: codeAt)
    }

    private func applyPrecision(_ call: FunctionCallExprSyntax, to style: inout NumberStyle, at: Int32) throws {
        func unsupported() -> ResolveAbort {
            failure(
                .unsupportedMember,
                at: at,
                item: "precision \(text(of: call.arguments))",
                alternative: "write .precision(.fractionLength(2)) or .precision(.fractionLength(0...2)) with literals up to \(maximumFractionLength)"
            )
        }
        guard call.arguments.count == 1, let argument = call.arguments.first, argument.label == nil,
              let inner = argument.expression.as(FunctionCallExprSyntax.self), inner.trailingClosure == nil,
              let callee = inner.calledExpression.as(MemberAccessExprSyntax.self), callee.base == nil,
              callee.declName.baseName.text == "fractionLength", inner.arguments.count == 1,
              let value = inner.arguments.first, value.label == nil else {
            throw unsupported()
        }
        if let length = fractionLiteral(value.expression) {
            style.precision = 1
            style.minimum = length
            style.maximum = length
            return
        }
        guard let sequence = value.expression.as(SequenceExprSyntax.self), case .binary("...", .leaf(let lower), .leaf(let upper), _) = try fold(sequence),
              let minimum = fractionLiteral(lower), let maximum = fractionLiteral(upper), minimum <= maximum else {
            throw unsupported()
        }
        style.precision = 2
        style.minimum = minimum
        style.maximum = maximum
    }

    private func fractionLiteral(_ syntax: ExprSyntax) -> Int? {
        guard let literal = syntax.as(IntegerLiteralExprSyntax.self), let value = Int(literal.literal.text.filter { $0 != "_" }),
              value <= maximumFractionLength else { return nil }
        return value
    }

    func formatLowering(_ call: FunctionCallExprSyntax, owner: String) throws -> (valueIndex: Int, formatIndex: Int, value: Expr)? {
        let arguments = Array(call.arguments)
        guard let formatIndex = arguments.firstIndex(where: { $0.label?.text == "format" }) else { return nil }
        let at = position(of: arguments[formatIndex])
        if owner == "TextField" {
            throw failure(.unsupportedMember, at: at, item: "TextField(value:format:)", alternative: "bind TextField(text:) to a String and read it with Double(text)")
        }
        let valueLabel: String? = owner == "Text" ? nil : "value"
        guard owner == "Text" || owner == "LabeledContent", formatIndex > 0, arguments[formatIndex - 1].label?.text == valueLabel else {
            throw failure(.unsupportedMember, at: at, item: "\(owner)(format:)", alternative: "format the value with formatted(...) and pass the String")
        }
        try requireFoundation("format:", at: at)
        let valueSyntax = arguments[formatIndex - 1].expression
        if let duration = try durationTimeText(valueSyntax, format: arguments[formatIndex].expression, at: at) {
            return (formatIndex - 1, formatIndex, duration)
        }
        let start = solver.variableCount
        let value = try expression(valueSyntax)
        solver.applyLiteralDefaults(from: start)
        let type = solver.shallow(value.type)
        if type == .date {
            return (formatIndex - 1, formatIndex, try formattedWithStyle(base: value, arguments[formatIndex].expression, at: at))
        }
        guard type == .int || type == .double else {
            if solver.isPoisoned(value.type) { throw ResolveAbort() }
            throw failure(.unsupportedType, at: at, item: "format: for \(solver.describe(type))", alternative: "format an Int or a Double")
        }
        let style = try numberStyle(arguments[formatIndex].expression)
        return (formatIndex - 1, formatIndex, formattedNumber(value, style, at: at))
    }

    private func durationTimeText(_ valueSyntax: ExprSyntax, format: ExprSyntax, at: Int32) throws -> Expr? {
        guard let call = valueSyntax.as(FunctionCallExprSyntax.self), let callee = call.calledExpression.as(MemberAccessExprSyntax.self),
              callee.base.map({ text(of: $0) }) == "Duration", nominalType(named: "Duration") == nil else { return nil }
        let alternative = "write Text(Duration.seconds(value), format: .time(pattern: .minuteSecond)), .hourMinute or .hourMinuteSecond"
        guard callee.declName.baseName.text == "seconds", call.arguments.count == 1, call.arguments.first?.label == nil,
              call.trailingClosure == nil, let secondsSyntax = call.arguments.first?.expression else {
            throw failure(.unsupportedMember, at: position(of: call), item: "Duration other than Duration.seconds(value)", alternative: alternative)
        }
        let patterns = ["minuteSecond", "hourMinute", "hourMinuteSecond"]
        guard let style = format.as(FunctionCallExprSyntax.self), let styleName = style.calledExpression.as(MemberAccessExprSyntax.self),
              styleName.base == nil, styleName.declName.baseName.text == "time", style.arguments.count == 1,
              style.arguments.first?.label?.text == "pattern", style.trailingClosure == nil,
              let pattern = style.arguments.first?.expression.as(MemberAccessExprSyntax.self), pattern.base == nil,
              let index = patterns.firstIndex(of: pattern.declName.baseName.text) else {
            throw failure(.unsupportedMember, at: position(of: format), item: "format \(text(of: format)) for a Duration", alternative: alternative)
        }
        let start = solver.variableCount
        let seconds = try expression(secondsSyntax)
        solver.applyLiteralDefaults(from: start)
        let number: Expr
        switch solver.shallow(seconds.type) {
        case .int: number = Expr(.builtin(.numericConversion, [seconds]), type: .double, position: seconds.position)
        case .double: number = seconds
        default: throw failure(.typeMismatch, at: seconds.position, item: "Duration.seconds of \(solver.describe(seconds.type))", alternative: alternative)
        }
        let patternValue = Expr(.integerLiteral(index, Double(index)), type: .int, position: at)
        return library(.durationTime, [number, patternValue], .string, at: at)
    }
}
