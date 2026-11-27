import EngineBytecode
import EngineDiagnostics
import EngineIR
import SwiftSyntax

let supportedNumberStyles = "use .number, .percent or .currency(code:), with .precision(.fractionLength(...)) or .precision(.significantDigits(...)), .grouping(.never), .sign(strategy: .always()) or, on .number, .notation(.compactName) or .notation(.scientific)"
let maximumFieldFractionLength = 15

private let groupingCodes: [String: NumberGroupingCode] = ["automatic": .automatic, "never": .never]
private let notationCodes: [String: NumberNotationCode] = ["automatic": .automatic, "compactName": .compactName, "scientific": .scientific]
private let signMembers: [String: NumberSignCode] = ["automatic": .automatic, "never": .never]
private let signCalls: [String: NumberSignCode] = ["always": .always]
private let precisionKinds: [String: (single: NumberPrecisionKind, range: NumberPrecisionKind, halfOpenRange: NumberPrecisionKind)] = [
    "fractionLength": (.fractionLength, .fractionRange, .fractionHalfOpenRange),
    "significantDigits": (.significantDigits, .significantRange, .significantHalfOpenRange),
]
private let partialRangeOperators: Set<String> = ["...", "..<"]

struct NumberStyle {
    var kind = NumberFormatKind.number
    var currencyCode: Expr?
    var precisionKind = NumberPrecisionKind.automatic
    var precision: Expr?
    var replacedPrecisions: [Expr] = []
    var literalBounds: (lower: Int, upper: Int)?
    var grouping = NumberGroupingCode.unset
    var sign = NumberSignCode.unset
    var notation = NumberNotationCode.unset

}

private enum NumberStyleModifier: String {
    case precision
    case grouping
    case sign
    case notation
}

extension Resolver {
    func numberStyle(_ syntax: ExprSyntax) throws -> NumberStyle {
        var modifiers: [FunctionCallExprSyntax] = []
        var current = syntax
        while let call = current.as(FunctionCallExprSyntax.self), let callee = call.calledExpression.as(MemberAccessExprSyntax.self), let base = callee.base {
            modifiers.insert(call, at: 0)
            current = base
        }
        var style = try numberStyleRoot(current, whole: syntax)
        for call in modifiers {
            guard let callee = call.calledExpression.as(MemberAccessExprSyntax.self), callee.declName.argumentNames == nil,
                  call.trailingClosure == nil, call.additionalTrailingClosures.isEmpty,
                  let modifier = NumberStyleModifier(rawValue: callee.declName.baseName.text) else {
                throw failure(.unsupportedMember, at: position(of: call), item: "format style modifier \(text(of: call.calledExpression))", alternative: supportedNumberStyles)
            }
            switch modifier {
            case .precision: try applyPrecision(call, to: &style)
            case .grouping: try applyGrouping(call, to: &style)
            case .sign: try applySign(call, to: &style)
            case .notation: try applyNotation(call, to: &style)
            }
        }
        return style
    }

    private func numberStyleRoot(_ syntax: ExprSyntax, whole: ExprSyntax) throws -> NumberStyle {
        let at = position(of: syntax)
        if let member = syntax.as(MemberAccessExprSyntax.self), member.base == nil, member.declName.argumentNames == nil {
            switch member.declName.baseName.text {
            case "number": return NumberStyle(kind: .number)
            case "percent": return NumberStyle(kind: .percent)
            default: break
            }
        }
        if let call = syntax.as(FunctionCallExprSyntax.self), call.trailingClosure == nil, call.additionalTrailingClosures.isEmpty,
           let callee = call.calledExpression.as(MemberAccessExprSyntax.self), callee.base == nil, callee.declName.argumentNames == nil,
           callee.declName.baseName.text == "currency" {
            return NumberStyle(kind: .currency, currencyCode: try currencyCode(call, at: at))
        }
        throw failure(.unsupportedMember, at: at, item: "format style \(text(of: whole))", alternative: supportedNumberStyles)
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

    private func onlyArgument(_ call: FunctionCallExprSyntax, label: String?) -> ExprSyntax? {
        guard call.arguments.count == 1, let argument = call.arguments.first, argument.label?.text == label else { return nil }
        return argument.expression
    }

    private func implicitMember(_ syntax: ExprSyntax) -> String? {
        guard let member = syntax.as(MemberAccessExprSyntax.self), member.base == nil, member.declName.argumentNames == nil else { return nil }
        return member.declName.baseName.text
    }

    private func applyGrouping(_ call: FunctionCallExprSyntax, to style: inout NumberStyle) throws {
        guard let argument = onlyArgument(call, label: nil), let name = implicitMember(argument), let code = groupingCodes[name] else {
            throw failure(.unsupportedMember, at: position(of: call), item: "grouping \(text(of: call.arguments))", alternative: "write .grouping(.never) or .grouping(.automatic)")
        }
        style.grouping = code
    }

    private func applyNotation(_ call: FunctionCallExprSyntax, to style: inout NumberStyle) throws {
        guard let argument = onlyArgument(call, label: nil), let name = implicitMember(argument), let code = notationCodes[name] else {
            throw failure(.unsupportedMember, at: position(of: call), item: "notation \(text(of: call.arguments))", alternative: "write .notation(.compactName), .notation(.scientific) or .notation(.automatic)")
        }
        guard style.kind == .number else {
            throw failure(.unsupportedMember, at: position(of: call), item: "notation on a percent or currency style", alternative: "use .notation on .number")
        }
        style.notation = code
    }

    private func applySign(_ call: FunctionCallExprSyntax, to style: inout NumberStyle) throws {
        func unsupported() -> ResolveAbort {
            failure(.unsupportedMember, at: position(of: call), item: "sign \(text(of: call.arguments))", alternative: "write .sign(strategy: .always()), .sign(strategy: .never) or .sign(strategy: .automatic)")
        }
        guard let argument = onlyArgument(call, label: "strategy") else { throw unsupported() }
        if let name = implicitMember(argument), let code = signMembers[name] {
            style.sign = code
            return
        }
        guard let strategy = argument.as(FunctionCallExprSyntax.self), strategy.arguments.isEmpty, strategy.trailingClosure == nil,
              strategy.additionalTrailingClosures.isEmpty, let name = implicitMember(strategy.calledExpression), let code = signCalls[name] else {
            throw unsupported()
        }
        style.sign = code
    }

    private func applyPrecision(_ call: FunctionCallExprSyntax, to style: inout NumberStyle) throws {
        let alternative = "write .precision(.fractionLength(2)), .precision(.fractionLength(0...2)), .precision(.significantDigits(3)) or .precision(.significantDigits(1...3)), with an Int, a ClosedRange<Int> or a Range<Int>"
        guard let argument = onlyArgument(call, label: nil), let inner = argument.as(FunctionCallExprSyntax.self),
              inner.trailingClosure == nil, inner.additionalTrailingClosures.isEmpty,
              let name = implicitMember(inner.calledExpression), let kinds = precisionKinds[name],
              let valueSyntax = onlyArgument(inner, label: nil) else {
            throw failure(.unsupportedMember, at: position(of: call), item: "precision \(text(of: call.arguments))", alternative: alternative)
        }
        if isPartialRange(valueSyntax) {
            throw failure(.unsupportedSyntax, at: position(of: valueSyntax), item: "partial range \(text(of: valueSyntax)) as a precision", alternative: alternative)
        }
        let start = solver.variableCount
        let value = try expression(valueSyntax)
        solver.applyLiteralDefaults(from: start)
        if let replaced = style.precision {
            style.replacedPrecisions.append(replaced)
        }
        style.literalBounds = nil
        switch solver.shallow(value.type) {
        case .int:
            style.precisionKind = kinds.single
            style.precision = value
            if let length = literalInteger(valueSyntax) {
                guard (0...maximumFormatPrecision).contains(length) else {
                    throw failure(.wrongArguments, at: position(of: valueSyntax), item: "precision \(length), which Foundation traps on or ignores after building a pattern that long", alternative: "write a precision from 0 to \(maximumFormatPrecision)")
                }
                style.literalBounds = (length, length)
            }
        case .range(closed: true):
            style.precisionKind = kinds.range
            style.precision = value
            style.literalBounds = try literalRange(valueSyntax, operator: "...")
        case .range(closed: false):
            style.precisionKind = kinds.halfOpenRange
            style.precision = value
            _ = try literalRange(valueSyntax, operator: "..<")
        default:
            if solver.isPoisoned(value.type) { throw ResolveAbort() }
            throw failure(.typeMismatch, at: position(of: valueSyntax), item: "precision of type \(solver.describe(value.type))", alternative: alternative)
        }
    }

    private func isPartialRange(_ syntax: ExprSyntax) -> Bool {
        if let postfix = syntax.as(PostfixOperatorExprSyntax.self) { return partialRangeOperators.contains(postfix.operator.text) }
        if let prefix = syntax.as(PrefixOperatorExprSyntax.self) { return partialRangeOperators.contains(prefix.operator.text) }
        return false
    }

    private func literalInteger(_ syntax: ExprSyntax) -> Int? {
        if let tuple = syntax.as(TupleExprSyntax.self), tuple.elements.count == 1, let only = tuple.elements.first, only.label == nil {
            return literalInteger(only.expression)
        }
        if let prefix = syntax.as(PrefixOperatorExprSyntax.self), prefix.operator.text == "-" {
            return literalInteger(prefix.expression).map { 0 &- $0 }
        }
        guard let literal = syntax.as(IntegerLiteralExprSyntax.self) else { return nil }
        return Int(literal.literal.text.filter { $0 != "_" })
    }

    private func literalRange(_ syntax: ExprSyntax, operator name: String) throws -> (lower: Int, upper: Int)? {
        guard let sequence = syntax.as(SequenceExprSyntax.self), case .binary(name, .leaf(let lower), .leaf(let upper), _) = try fold(sequence),
              let lowerValue = literalInteger(lower), let upperValue = literalInteger(upper) else { return nil }
        guard lowerValue <= upperValue else {
            throw failure(.wrongArguments, at: position(of: syntax), item: "precision range \(text(of: syntax)), whose lower bound is above its upper bound, which Swift traps on", alternative: "write the smaller bound first")
        }
        return (lowerValue, upperValue)
    }

    func formattedNumber(_ value: Expr, _ style: NumberStyle, at: Int32) -> Expr {
        let function: LibraryFunction = solver.shallow(value.type) == .int ? .formatInteger : .formatDouble
        return numberFormatting(value, style, at: at) { arguments in
            self.library(function, arguments, .string, at: at)
        }
    }

    func numberFormatting(_ value: Expr, _ style: NumberStyle, at: Int32, build: ([Expr]) -> Expr) -> Expr {
        let code = style.currencyCode ?? Expr(.stringLiteral(""), type: .string, position: at)
        let zero = integerConstant(0, at: at)
        guard style.precisionKind.isRange || !style.replacedPrecisions.isEmpty, let precision = style.precision else {
            let bound = style.precision.map { checkedPrecision($0, at: at) } ?? zero
            return build(numberFormatArguments(value, code: code, lower: bound, upper: zero, style, at: at))
        }
        let locals = LoopLocals(resolver: self, at: at)
        let valueLocal = locals.variable("", value.type, mutable: false)
        let codeLocal = locals.variable("", .string, mutable: false)
        let precisionLocal = locals.variable("", precision.type, mutable: false)
        var statements: [Stmt] = [.declare(valueLocal, value), .declare(codeLocal, code)]
        statements += style.replacedPrecisions.map { Stmt.expression($0) }
        let bounds: (lower: Expr, upper: Expr)
        if style.precisionKind.isRange {
            statements.append(.declare(precisionLocal, precision))
            bounds = (library(.rangeLowerBound, [locals.read(precisionLocal)], .int, at: at), library(.rangeUpperBound, [locals.read(precisionLocal)], .int, at: at))
        } else {
            statements.append(.declare(precisionLocal, checkedPrecision(precision, at: at)))
            bounds = (locals.read(precisionLocal), zero)
        }
        let built = build(numberFormatArguments(locals.read(valueLocal), code: locals.read(codeLocal), lower: bounds.lower, upper: bounds.upper, style, at: at))
        let result = locals.variable("", built.type)
        return locals.value(statements + [locals.assign(result, built)], result: result)
    }

    private func checkedPrecision(_ value: Expr, at: Int32) -> Expr {
        library(.checkFormatPrecision, [value], .int, at: value.position)
    }

    private func numberFormatArguments(_ value: Expr, code: Expr, lower: Expr, upper: Expr, _ style: NumberStyle, at: Int32) -> [Expr] {
        [
            value,
            integerConstant(style.kind.rawValue, at: at),
            code,
            integerConstant(style.precisionKind.rawValue, at: at),
            lower,
            upper,
            integerConstant(style.grouping.rawValue, at: at),
            integerConstant(style.sign.rawValue, at: at),
            integerConstant(style.notation.rawValue, at: at),
        ]
    }
}
