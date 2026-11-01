import EngineDiagnostics
import SwiftDiagnostics
@_spi(RawSyntax) @_spi(Testing) import SwiftParser
import SwiftParserDiagnostics
@_spi(RawSyntax) import SwiftSyntax

public struct ParsedSource {
    public let tree: SourceFileSyntax
    public let map: SourceMap
    public let diagnostics: [EngineDiagnostics.Diagnostic]
}

private let maximumNestingLevel = 96
private let maximumSyntaxDepth = 1024
private let maximumSourceBytes = 1 << 20
private let maximumSquareBracketDepth = 12
private let squareBracketParsingBudget = 1 << 16

private func offsetExceedingSquareBracketBudget(in source: UnsafeBufferPointer<UInt8>) -> Int32? {
    let openingBrackets = source.reduce(0) { $0 + ($1 == UInt8(ascii: "[") ? 1 : 0) }
    guard openingBrackets > maximumSquareBracketDepth else { return nil }
    var depth = 0
    var spent = 0
    var offset = 0
    var tracker = LookaheadTracker()
    return withUnsafeMutablePointer(to: &tracker) { lookahead in
        for lexeme in Lexer.tokenize(source, lookaheadTracker: lookahead, experimentalFeatures: []) {
            if lexeme.rawTokenKind == .endOfFile {
                return nil
            }
            if lexeme.rawTokenKind == .leftSquare {
                depth += 1
                spent += 1 << min(depth, maximumSquareBracketDepth + 1)
                if depth > maximumSquareBracketDepth || spent > squareBracketParsingBudget {
                    return Int32(offset + lexeme.textRange.lowerBound)
                }
            } else if lexeme.rawTokenKind == .rightSquare {
                depth = max(depth - 1, 0)
            }
            offset += lexeme.byteLength
        }
        return nil
    }
}

private func rejection(of source: String, map: SourceMap) -> EngineDiagnostics.Diagnostic? {
    if source.utf8.count > maximumSourceBytes {
        return EngineDiagnostics.Diagnostic(code: .unsupportedSyntax, position: .unknown, item: "source is too large")
    }
    var utf8Source = source
    if let offset = utf8Source.withUTF8(offsetExceedingSquareBracketBudget) {
        return EngineDiagnostics.Diagnostic(
            code: .unsupportedSyntax,
            position: map.position(atUTF8Offset: offset),
            item: "square brackets are nested too deeply"
        )
    }
    return nil
}

private func firstNodeBeyondDepthLimit(in root: Syntax) -> Syntax? {
    var pending: [(node: Syntax, depth: Int)] = [(root, 0)]
    while let (node, depth) = pending.popLast() {
        if depth > maximumSyntaxDepth {
            return node
        }
        for child in node.children(viewMode: .sourceAccurate) {
            pending.append((child, depth + 1))
        }
    }
    return nil
}

public func parse(source: String) -> ParsedSource {
    let map = SourceMap(source: source)
    if let rejected = rejection(of: source, map: map) {
        return ParsedSource(tree: Parser.parse(source: ""), map: map, diagnostics: [rejected])
    }
    var utf8Source = source
    let tree = utf8Source.withUTF8 { Parser.parse(source: $0, maximumNestingLevel: maximumNestingLevel) }
    if let tooDeep = firstNodeBeyondDepthLimit(in: Syntax(tree)) {
        let diagnostic = EngineDiagnostics.Diagnostic(
            code: .unsupportedSyntax,
            position: map.position(atUTF8Offset: Int32(tooDeep.position.utf8Offset)),
            item: "source is nested too deeply"
        )
        return ParsedSource(tree: tree, map: map, diagnostics: [diagnostic])
    }
    guard tree.hasError else {
        return ParsedSource(tree: tree, map: map, diagnostics: [])
    }
    let diagnostics = ParseDiagnosticsGenerator.diagnostics(for: tree).map { diagnostic in
        EngineDiagnostics.Diagnostic(
            code: .syntaxError,
            position: map.position(atUTF8Offset: Int32(diagnostic.node.positionAfterSkippingLeadingTrivia.utf8Offset)),
            item: diagnostic.message
        )
    }
    return ParsedSource(tree: tree, map: map, diagnostics: diagnostics)
}
