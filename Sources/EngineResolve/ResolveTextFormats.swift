import EngineDiagnostics
import EngineIR
import SwiftSyntax

let formattedTextPartAPI = -7

enum FormattedValue {
    case integer
    case floating

    var conversions: Set<Unicode.Scalar> {
        switch self {
        case .integer: ["d", "i", "o", "u", "x", "X"]
        case .floating: ["f", "F", "e", "E", "g", "G", "a", "A"]
        }
    }

    var lengths: [String] {
        switch self {
        case .integer: ["ll", "l", ""]
        case .floating: ["l", ""]
        }
    }
}

extension Resolver {
    func formattedPart(_ interpolation: ExpressionSegmentSyntax) throws -> Expr? {
        let elements = Array(interpolation.expressions)
        guard elements.count == 2, elements[0].label == nil else { return nil }
        switch elements[1].label?.text {
        case "specifier": return try specifierPart(interpolation, elements)
        case "format": return try formatStylePart(interpolation, value: elements[0].expression, format: elements[1].expression)
        case "style": return try dateStylePart(interpolation, value: elements[0].expression, style: elements[1].expression)
        default: return nil
        }
    }

    private func specifierPart(_ interpolation: ExpressionSegmentSyntax, _ elements: [LabeledExprSyntax]) throws -> Expr {
        let at = position(of: interpolation)
        let start = solver.variableCount
        let value = try expression(elements[0].expression)
        solver.applyLiteralDefaults(from: start)
        if solver.isPoisoned(value.type) { throw ResolveAbort() }
        let kind: FormattedValue
        switch solver.shallow(value.type) {
        case .int: kind = .integer
        case .double: kind = .floating
        default:
            throw failure(.typeMismatch, at: at, item: "specifier on \(solver.describe(value.type))", alternative: "format an Int or a Double")
        }
        let specifierSyntax = elements[1].expression
        guard let literal = specifierSyntax.as(StringLiteralExprSyntax.self), literal.openingPounds == nil,
              let specifier = literal.representedLiteralValue else {
            throw failure(
                .unsupportedSyntax,
                at: at,
                item: "format specifier that is not a string literal",
                alternative: "write the specifier as a literal, such as \"%.1f\""
            )
        }
        guard isSafeFormatSpecifier(specifier, for: kind) else {
            throw failure(
                .unsupportedSyntax,
                at: at,
                item: "format specifier \"\(specifier)\"",
                alternative: kind == .integer ? "use one integer conversion, such as %d or %05lld" : "use one floating-point conversion, such as %.2f"
            )
        }
        let specifierValue = Expr(.stringLiteral(specifier), type: .string, position: at)
        return Expr(.view(api: formattedTextPartAPI, arguments: [value, specifierValue]), type: .view, position: at)
    }
}

func isSafeFormatSpecifier(_ specifier: String, for value: FormattedValue) -> Bool {
    let characters = Array(specifier.unicodeScalars)
    var index = 0
    var conversions = 0
    func digits(upTo limit: Int) -> Bool {
        var count = 0
        while index < characters.count, ("0"..."9").contains(characters[index]) {
            count += 1
            index += 1
        }
        return count <= limit
    }
    while index < characters.count {
        guard characters[index] == "%" else {
            index += 1
            continue
        }
        index += 1
        guard index < characters.count else { return false }
        if characters[index] == "%" {
            index += 1
            continue
        }
        conversions += 1
        var flags = 0
        while index < characters.count, "-+ 0#'".unicodeScalars.contains(characters[index]) {
            flags += 1
            index += 1
        }
        guard flags <= 5, digits(upTo: 2) else { return false }
        if index < characters.count, characters[index] == "." {
            index += 1
            guard digits(upTo: 2) else { return false }
        }
        guard let length = value.lengths.first(where: { matches($0, in: characters, at: index) }) else { return false }
        index += length.count
        guard index < characters.count, value.conversions.contains(characters[index]) else { return false }
        index += 1
    }
    return conversions == 1
}

private func matches(_ text: String, in characters: [Unicode.Scalar], at index: Int) -> Bool {
    let expected = Array(text.unicodeScalars)
    guard index + expected.count <= characters.count else { return false }
    return Array(characters[index..<index + expected.count]) == expected
}

enum FormatConversion: Equatable {
    case integer
    case floating
    case object
}

let maximumFormatConversions = 16

func formatConversions(_ format: String) -> [FormatConversion]? {
    let characters = Array(format.unicodeScalars)
    var index = 0
    var conversions: [FormatConversion] = []
    func digits(upTo limit: Int) -> Bool {
        var count = 0
        while index < characters.count, ("0"..."9").contains(characters[index]) {
            count += 1
            index += 1
        }
        return count <= limit
    }
    while index < characters.count {
        guard characters[index] == "%" else {
            index += 1
            continue
        }
        index += 1
        guard index < characters.count else { return nil }
        if characters[index] == "%" {
            index += 1
            continue
        }
        if characters[index] == "@" {
            conversions.append(.object)
            index += 1
            continue
        }
        var flags = 0
        while index < characters.count, "-+ 0#'".unicodeScalars.contains(characters[index]) {
            flags += 1
            index += 1
        }
        guard flags <= 5, digits(upTo: 2) else { return nil }
        if index < characters.count, characters[index] == "." {
            index += 1
            guard digits(upTo: 2) else { return nil }
        }
        guard let kind = [FormattedValue.integer, .floating].first(where: { value in
            value.lengths.contains { length in
                matches(length, in: characters, at: index)
                    && index + length.unicodeScalars.count < characters.count
                    && value.conversions.contains(characters[index + length.unicodeScalars.count])
            }
        }) else { return nil }
        let length = kind.lengths.first {
            matches($0, in: characters, at: index) && index + $0.unicodeScalars.count < characters.count
                && kind.conversions.contains(characters[index + $0.unicodeScalars.count])
        } ?? ""
        index += length.unicodeScalars.count + 1
        conversions.append(kind == .integer ? .integer : .floating)
        guard conversions.count <= maximumFormatConversions else { return nil }
    }
    return conversions
}
