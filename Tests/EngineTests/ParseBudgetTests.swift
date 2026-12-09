import EngineDiagnostics
@testable import EngineParse
import Foundation
import Testing

private func fastPassAccepts(_ source: String) -> Bool {
    var text = source
    text.makeContiguousUTF8()
    return text.withUTF8(squareBracketsStayWithinBudgetInOnePass)
}

private func lexerBracketRejection(_ source: String) -> Int32? {
    var text = source
    text.makeContiguousUTF8()
    return text.withUTF8(offsetExceedingSquareBracketBudgetByLexer)
}

@Test func bracketFastPathAcceptsManyShallowBracketsWithCommentsStringsAndInterpolations() {
    let lines = (0..<25).map { index in
        """
        let row\(index) = [\(index), \(index + 1)] // ] [ [[[[[[[[[[[[[
        /* outer /* nested ] [ */ ] */
        let label\(index) = "items [ ] \\" ] \\\\ \\(row\(index)[0])"
        let `default` = row\(index)[1] / 2
        """
    }.joined(separator: "\n")
    #expect(fastPassAccepts(lines))
    #expect(lexerBracketRejection(lines) == nil)
    let parsed = parse(source: lines)
    #expect(parsed.diagnostics.isEmpty)
}

@Test func closingBracketsHiddenInsideStringsCommentsAndLiteralsStillRejectAtExactOffset() {
    let cases = [
        "let x = " + String(repeating: "[", count: 12) + "\"]\"[0]" + String(repeating: "]", count: 12),
        "let x = " + String(repeating: "[", count: 12) + "\"\\\\\\\"]\"[0]" + String(repeating: "]", count: 12),
        "let x = " + String(repeating: "[", count: 12) + "// ]\n[0]" + String(repeating: "]", count: 12),
        "let x = " + String(repeating: "[", count: 12) + "/* ] */[0]" + String(repeating: "]", count: 12),
        "let x = " + String(repeating: "[", count: 12) + "/* /* ] */ ] */[0]" + String(repeating: "]", count: 12),
        "let x = " + String(repeating: "[", count: 12) + "#\"]\"#[0]" + String(repeating: "]", count: 12),
        "let x = " + String(repeating: "[", count: 12) + "\"\"\"\n]\n\"\"\"[0]" + String(repeating: "]", count: 12),
        "let x = " + String(repeating: "[", count: 12) + "']'[0]" + String(repeating: "]", count: 12),
        "let x = " + String(repeating: "[", count: 12) + "`a]b`[0]" + String(repeating: "]", count: 12),
        "let x = \"\\(" + String(repeating: "[", count: 13) + "0" + String(repeating: "]", count: 13) + ")\"",
    ]

    for source in cases {
        #expect(!fastPassAccepts(source))
        let expectedOffset = lexerBracketRejection(source)
        #expect(expectedOffset != nil)
        let parsed = parse(source: source)
        #expect(parsed.diagnostics.count == 1)
        let diagnostic = parsed.diagnostics.first
        #expect(diagnostic?.code == .unsupportedSyntax)
        #expect(diagnostic?.item == "square brackets are nested too deeply")
        if let expectedOffset {
            let expectedPosition = SourceMap(source: source).position(atUTF8Offset: expectedOffset)
            #expect(diagnostic?.line == expectedPosition.line)
            #expect(diagnostic?.column == expectedPosition.column)
        }
    }
}

@Test func multilineAndRawStringsWithShallowBracketsFallBackToLexerAndSucceed() {
    let multiline = (0..<16).map { "let a\($0) = [\($0)]" }.joined(separator: "\n")
        + "\nlet block = \"\"\"\n[[[[[[[[[[[[[[[\n\"\"\"\n"
    #expect(!fastPassAccepts(multiline))
    #expect(lexerBracketRejection(multiline) == nil)
    #expect(parse(source: multiline).diagnostics.isEmpty)

    let raw = (0..<16).map { "let a\($0) = [\($0)]" }.joined(separator: "\n")
        + "\nlet rawText = #\"[[[[[[[[[[[[[[[\"#\n"
    #expect(!fastPassAccepts(raw))
    #expect(lexerBracketRejection(raw) == nil)
    #expect(parse(source: raw).diagnostics.isEmpty)
}

@Test func repeatedTwelveDeepBracketsExceedingBudgetMatchLexerOffset() {
    let group = String(repeating: "[", count: 12) + "0" + String(repeating: "]", count: 12)
    let source = (0..<10).map { "let g\($0) = \(group)" }.joined(separator: "\n")
    #expect(!fastPassAccepts(source))
    let expectedOffset = lexerBracketRejection(source)
    #expect(expectedOffset != nil)
    let parsed = parse(source: source)
    #expect(parsed.diagnostics.count == 1)
    #expect(parsed.diagnostics.first?.item == "square brackets are nested too deeply")
    if let expectedOffset {
        let expectedPosition = SourceMap(source: source).position(atUTF8Offset: expectedOffset)
        #expect(parsed.diagnostics.first?.line == expectedPosition.line)
        #expect(parsed.diagnostics.first?.column == expectedPosition.column)
    }
}

@Test func oversizedSourceIsRejectedWithEmptySourceMap() {
    let oversized = String(repeating: "let x = 1\n", count: 110_000)
    let parsed = parse(source: oversized)
    #expect(parsed.source.isEmpty)
    #expect(parsed.diagnostics.count == 1)
    #expect(parsed.diagnostics.first?.code == .unsupportedSyntax)
    #expect(parsed.diagnostics.first?.item == "source is too large")
    #expect(parsed.map.position(atUTF8Offset: 500) == SourcePosition(line: 1, column: 501))
}
