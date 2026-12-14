import EngineDiagnostics
import SwiftDiagnostics
@_spi(RawSyntax) @_spi(Testing) import SwiftParser
import SwiftParserDiagnostics
@_spi(RawSyntax) import SwiftSyntax

public struct ParsedFile {
    public let name: String?
    public let source: String
    public let tree: SourceFileSyntax
    public let baseOffset: Int32
    public let isLibrary: Bool
    public let module: String?

    public init(name: String?, source: String, tree: SourceFileSyntax, baseOffset: Int32, isLibrary: Bool, module: String? = nil) {
        self.name = name
        self.source = source
        self.tree = tree
        self.baseOffset = baseOffset
        self.isLibrary = isLibrary
        self.module = module
    }
}

public struct ParsedSource {
    public let source: String
    public let tree: SourceFileSyntax
    public let files: [ParsedFile]
    public let map: SourceMap
    public let diagnostics: [EngineDiagnostics.Diagnostic]

    public init(
        source: String,
        tree: SourceFileSyntax,
        files: [ParsedFile]? = nil,
        map: SourceMap,
        diagnostics: [EngineDiagnostics.Diagnostic]
    ) {
        self.source = source
        self.tree = tree
        self.files = files ?? [ParsedFile(name: nil, source: source, tree: tree, baseOffset: 0, isLibrary: false)]
        self.map = map
        self.diagnostics = diagnostics
    }
}

private let maximumNestingLevel = 96
private let maximumSyntaxDepth = 1024
private let maximumSourceBytes = 1 << 20
private let maximumSourceFiles = 512
private let maximumSquareBracketDepth = 12
private let squareBracketParsingBudget = 1 << 16

private let interpolationDelimiter: UInt64 = 1
private let parenDelimiter: UInt64 = 2
private let bracketDelimiter: UInt64 = 3
private let maximumTrackedDelimiters = 32

private func isSimpleIdentifierByte(_ byte: UInt8) -> Bool {
    (byte >= UInt8(ascii: "a") && byte <= UInt8(ascii: "z"))
        || (byte >= UInt8(ascii: "A") && byte <= UInt8(ascii: "Z"))
        || (byte >= UInt8(ascii: "0") && byte <= UInt8(ascii: "9"))
        || byte == UInt8(ascii: "_")
}

func squareBracketsStayWithinBudgetInOnePass(_ source: UnsafeBufferPointer<UInt8>) -> Bool {
    guard let bytes = source.baseAddress else { return true }
    let count = source.count
    var index = 0
    var depth = 0
    var spent = 0
    var inString = false
    var delimiters: UInt64 = 0
    var delimiterCount = 0

    while index < count {
        let byte = bytes[index]
        if inString {
            if byte == 0 || byte == UInt8(ascii: "\n") || byte == UInt8(ascii: "\r") {
                return false
            }
            if byte == UInt8(ascii: "\"") {
                inString = false
                index += 1
                continue
            }
            if byte == UInt8(ascii: "\\") {
                guard index + 1 < count else { return false }
                let next = bytes[index + 1]
                if next == UInt8(ascii: "(") {
                    guard delimiterCount < maximumTrackedDelimiters else { return false }
                    delimiters = (delimiters << 2) | interpolationDelimiter
                    delimiterCount += 1
                    inString = false
                    index += 2
                    continue
                }
                if next == 0 || next == UInt8(ascii: "\n") || next == UInt8(ascii: "\r") {
                    return false
                }
                index += 2
                continue
            }
            index += 1
            continue
        }

        switch byte {
        case UInt8(ascii: "["):
            depth += 1
            spent += 1 << min(depth, maximumSquareBracketDepth + 1)
            if depth > maximumSquareBracketDepth || spent > squareBracketParsingBudget {
                return false
            }
            if delimiterCount > 0 {
                guard delimiterCount < maximumTrackedDelimiters else { return false }
                delimiters = (delimiters << 2) | bracketDelimiter
                delimiterCount += 1
            }
            index += 1
        case UInt8(ascii: "]"):
            if delimiterCount > 0 {
                guard (delimiters & 3) == bracketDelimiter else { return false }
                delimiters >>= 2
                delimiterCount -= 1
            }
            depth = max(depth - 1, 0)
            index += 1
        case UInt8(ascii: "\""):
            if index + 2 < count, bytes[index + 1] == UInt8(ascii: "\""), bytes[index + 2] == UInt8(ascii: "\"") {
                return false
            }
            inString = true
            index += 1
        case UInt8(ascii: "/"):
            if index + 1 < count, bytes[index + 1] == UInt8(ascii: "/") {
                index += 2
                while index < count {
                    let current = bytes[index]
                    if current == 0 { return false }
                    if current == UInt8(ascii: "\n") || current == UInt8(ascii: "\r") { break }
                    index += 1
                }
                continue
            }
            if index + 1 < count, bytes[index + 1] == UInt8(ascii: "*") {
                index += 2
                var commentDepth = 1
                while index < count, commentDepth > 0 {
                    let current = bytes[index]
                    if current == 0 { return false }
                    if current == UInt8(ascii: "/"), index + 1 < count, bytes[index + 1] == UInt8(ascii: "*") {
                        commentDepth += 1
                        index += 2
                    } else if current == UInt8(ascii: "*"), index + 1 < count, bytes[index + 1] == UInt8(ascii: "/") {
                        commentDepth -= 1
                        index += 2
                    } else {
                        index += 1
                    }
                }
                if commentDepth != 0 { return false }
                continue
            }
            if index + 1 < count {
                let next = bytes[index + 1]
                if next != UInt8(ascii: " "), next != UInt8(ascii: "\t"), next != UInt8(ascii: "\n"), next != UInt8(ascii: "\r") {
                    var look = index + 1
                    while look < count {
                        let current = bytes[look]
                        if current == UInt8(ascii: "\n") || current == UInt8(ascii: "\r") { break }
                        if current == UInt8(ascii: "/") { return false }
                        look += 1
                    }
                }
            }
            index += 1
        case UInt8(ascii: "("):
            if delimiterCount > 0 {
                guard delimiterCount < maximumTrackedDelimiters else { return false }
                delimiters = (delimiters << 2) | parenDelimiter
                delimiterCount += 1
            }
            index += 1
        case UInt8(ascii: ")"):
            if delimiterCount > 0 {
                let top = delimiters & 3
                guard top == parenDelimiter || top == interpolationDelimiter else { return false }
                delimiters >>= 2
                delimiterCount -= 1
                if top == interpolationDelimiter {
                    inString = true
                }
            }
            index += 1
        case UInt8(ascii: "{"), UInt8(ascii: "}"):
            if delimiterCount > 0 { return false }
            index += 1
        case UInt8(ascii: "`"):
            var scan = index + 1
            while scan < count, isSimpleIdentifierByte(bytes[scan]) {
                scan += 1
            }
            guard scan > index + 1, scan < count, bytes[scan] == UInt8(ascii: "`") else { return false }
            index = scan + 1
        case 0, UInt8(ascii: "#"), UInt8(ascii: "'"):
            return false
        default:
            index += 1
        }
    }

    return !inString && delimiterCount == 0
}

func offsetExceedingSquareBracketBudgetByLexer(_ source: UnsafeBufferPointer<UInt8>) -> Int32? {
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

private func offsetExceedingSquareBracketBudget(in source: UnsafeBufferPointer<UInt8>) -> Int32? {
    let openingBrackets = source.reduce(0) { $0 + ($1 == UInt8(ascii: "[") ? 1 : 0) }
    guard openingBrackets > maximumSquareBracketDepth else { return nil }
    if squareBracketsStayWithinBudgetInOnePass(source) {
        return nil
    }
    return offsetExceedingSquareBracketBudgetByLexer(source)
}

private func rejection(of source: String, map: SourceMap, baseOffset: Int32 = 0) -> EngineDiagnostics.Diagnostic? {
    var utf8Source = source
    if let offset = utf8Source.withUTF8(offsetExceedingSquareBracketBudget) {
        return EngineDiagnostics.Diagnostic(
            code: .unsupportedSyntax,
            position: map.position(atUTF8Offset: baseOffset + offset),
            item: "square brackets are nested too deeply"
        )
    }
    return nil
}

private func offsetBeyondDepthLimit(in root: RawSyntax) -> Int? {
    var pending: [(node: RawSyntax, depth: Int, offset: Int)] = [(root, 0, 0)]
    while let (node, depth, offset) = pending.popLast() {
        guard let layout = node.layoutView else { continue }
        var childOffset = offset
        var lastChildOffset: Int?
        for child in layout.children {
            guard let child else { continue }
            if SyntaxTreeViewMode.sourceAccurate.shouldTraverse(node: child) {
                lastChildOffset = childOffset
                if depth < maximumSyntaxDepth, !child.isToken {
                    pending.append((child, depth + 1, childOffset))
                }
            }
            childOffset += child.byteLength
        }
        if depth == maximumSyntaxDepth, let lastChildOffset {
            return lastChildOffset
        }
    }
    return nil
}

public func parse(source original: String) -> ParsedSource {
    if original.utf8.count > maximumSourceBytes {
        let rejected = EngineDiagnostics.Diagnostic(code: .unsupportedSyntax, position: .unknown, item: "source is too large")
        return ParsedSource(source: "", tree: Parser.parse(source: ""), map: SourceMap(source: ""), diagnostics: [rejected])
    }
    var source = original
    source.makeContiguousUTF8()
    let map = SourceMap(source: source)
    let parsed = parseUnit(name: nil, source: source, baseOffset: 0, isLibrary: false, map: map)
    return ParsedSource(
        source: parsed.file.source,
        tree: parsed.file.tree,
        files: [parsed.file],
        map: map,
        diagnostics: parsed.diagnostics
    )
}

public func parse(files input: [SourceFile]) -> ParsedSource {
    guard !input.isEmpty else {
        let rejected = EngineDiagnostics.Diagnostic(code: .syntaxError, position: .unknown, item: "no source files")
        return ParsedSource(source: "", tree: Parser.parse(source: ""), files: [], map: SourceMap(source: ""), diagnostics: [rejected])
    }
    guard input.count <= maximumSourceFiles else {
        let rejected = EngineDiagnostics.Diagnostic(code: .unsupportedSyntax, position: .unknown, item: "too many source files")
        return ParsedSource(source: "", tree: Parser.parse(source: ""), files: [], map: SourceMap(source: ""), diagnostics: [rejected])
    }
    var totalBytes = 0
    for file in input {
        totalBytes += file.content.utf8.count
        if totalBytes > maximumSourceBytes {
            let rejected = EngineDiagnostics.Diagnostic(code: .unsupportedSyntax, position: .unknown, item: "source is too large")
            return ParsedSource(source: "", tree: Parser.parse(source: ""), files: [], map: SourceMap(source: ""), diagnostics: [rejected])
        }
    }
    var contiguous: [SourceFile] = []
    contiguous.reserveCapacity(input.count)
    for file in input {
        var content = file.content
        content.makeContiguousUTF8()
        contiguous.append(file.withContent(content))
    }
    let map = SourceMap(files: contiguous)
    var parsedFiles: [ParsedFile] = []
    parsedFiles.reserveCapacity(contiguous.count)
    var diagnostics: [EngineDiagnostics.Diagnostic] = []
    for (index, file) in contiguous.enumerated() {
        let baseOffset = map.baseOffset(ofFile: index)
        let parsed = parseUnit(name: file.name, source: file.content, baseOffset: baseOffset, isLibrary: file.isLibrary, module: file.module, map: map)
        parsedFiles.append(parsed.file)
        diagnostics.append(contentsOf: parsed.diagnostics)
    }
    let entry = parsedFiles.last(where: { !$0.isLibrary }) ?? parsedFiles[0]
    return ParsedSource(
        source: entry.source,
        tree: entry.tree,
        files: parsedFiles,
        map: map,
        diagnostics: diagnostics
    )
}

private func parseUnit(
    name: String?,
    source: String,
    baseOffset: Int32,
    isLibrary: Bool,
    module: String? = nil,
    map: SourceMap
) -> (file: ParsedFile, diagnostics: [EngineDiagnostics.Diagnostic]) {
    if let rejected = rejection(of: source, map: map, baseOffset: baseOffset) {
        let empty = ParsedFile(name: name, source: "", tree: Parser.parse(source: ""), baseOffset: baseOffset, isLibrary: isLibrary, module: module)
        return (empty, [rejected])
    }
    var utf8Source = source
    let tree = utf8Source.withUTF8 { Parser.parse(source: $0, maximumNestingLevel: maximumNestingLevel) }
    let file = ParsedFile(name: name, source: source, tree: tree, baseOffset: baseOffset, isLibrary: isLibrary, module: module)
    if let tooDeep = offsetBeyondDepthLimit(in: Syntax(tree).raw) {
        let diagnostic = EngineDiagnostics.Diagnostic(
            code: .unsupportedSyntax,
            position: map.position(atUTF8Offset: baseOffset + Int32(tooDeep)),
            item: "source is nested too deeply"
        )
        return (file, [diagnostic])
    }
    guard tree.hasError else {
        return (file, [])
    }
    let diagnostics = ParseDiagnosticsGenerator.diagnostics(for: tree).map { diagnostic in
        EngineDiagnostics.Diagnostic(
            code: .syntaxError,
            position: map.position(atUTF8Offset: baseOffset + Int32(diagnostic.node.positionAfterSkippingLeadingTrivia.utf8Offset)),
            item: diagnostic.message
        )
    }
    return (file, diagnostics)
}
