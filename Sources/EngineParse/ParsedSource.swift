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
