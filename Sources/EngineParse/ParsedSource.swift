import EngineDiagnostics
import SwiftDiagnostics
import SwiftParser
import SwiftParserDiagnostics
import SwiftSyntax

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

private func offsetExceedingSquareBracketBudget(in source: String) -> Int32? {
    var depth = 0
    var spent = 0
    var offset: Int32 = 0
    for byte in source.utf8 {
        if byte == UInt8(ascii: "[") {
            depth += 1
            spent += 1 << min(depth, maximumSquareBracketDepth + 1)
            if depth > maximumSquareBracketDepth || spent > squareBracketParsingBudget {
                return offset
            }
        } else if byte == UInt8(ascii: "]") {
            depth = max(depth - 1, 0)
        }
        offset += 1
    }
    return nil
}

private func rejection(of source: String, map: SourceMap) -> EngineDiagnostics.Diagnostic? {
    if source.utf8.count > maximumSourceBytes {
        return EngineDiagnostics.Diagnostic(code: .unsupportedSyntax, position: .unknown, item: "source is too large")
    }
    if let offset = offsetExceedingSquareBracketBudget(in: source) {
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
