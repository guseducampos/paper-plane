import EngineDiagnostics
@_spi(RawSyntax) import SwiftParser
@_spi(RawSyntax) import SwiftSyntax

private let streamingMaximumSourceBytes = 1 << 20
private let streamingMaximumNestingLevel = 96

public struct StreamingParseSnapshot {
    public let completeItemCount: Int
    public let completePrefixEndOffset: Int
    public let hasIncompleteTail: Bool
    public let declaredTopLevelNames: [String]
    public let hasCompleteContentView: Bool
    public let completePrefixSource: String
    public let hardDiagnostics: [EngineDiagnostics.Diagnostic]

    public init(
        completeItemCount: Int,
        completePrefixEndOffset: Int,
        hasIncompleteTail: Bool,
        declaredTopLevelNames: [String],
        hasCompleteContentView: Bool,
        completePrefixSource: String,
        hardDiagnostics: [EngineDiagnostics.Diagnostic]
    ) {
        self.completeItemCount = completeItemCount
        self.completePrefixEndOffset = completePrefixEndOffset
        self.hasIncompleteTail = hasIncompleteTail
        self.declaredTopLevelNames = declaredTopLevelNames
        self.hasCompleteContentView = hasCompleteContentView
        self.completePrefixSource = completePrefixSource
        self.hardDiagnostics = hardDiagnostics
    }
}

public struct TopLevelBoundaryScanner: Sendable {
    private var braceDepth = 0
    private var parenDepth = 0
    private var bracketDepth = 0
    private var inLineComment = false
    private var blockCommentDepth = 0
    private var inString = false
    private var inMultilineString = false
    private var escaped = false
    private var previousByte: UInt8 = 0
    private var quoteRun = 0
    private var sawNonTriviaAtTopLevel = false

    public init() {}

    public var isAtTopLevel: Bool {
        braceDepth == 0 && parenDepth == 0 && bracketDepth == 0 && !inLineComment && blockCommentDepth == 0 && !inString && !inMultilineString
    }

    public mutating func feed(_ chunk: String) -> Bool {
        var crossedBoundary = false
        let bytes = Array(chunk.utf8)
        var index = 0
        while index < bytes.count {
            let byte = bytes[index]
            if inLineComment {
                if byte == UInt8(ascii: "\n") || byte == UInt8(ascii: "\r") {
                    inLineComment = false
                    if isAtTopLevel, sawNonTriviaAtTopLevel {
                        crossedBoundary = true
                        sawNonTriviaAtTopLevel = false
                    }
                }
                previousByte = byte
                index += 1
                continue
            }
            if blockCommentDepth > 0 {
                if previousByte == UInt8(ascii: "/"), byte == UInt8(ascii: "*") {
                    blockCommentDepth += 1
                    previousByte = 0
                } else if previousByte == UInt8(ascii: "*"), byte == UInt8(ascii: "/") {
                    blockCommentDepth -= 1
                    previousByte = 0
                } else {
                    previousByte = byte
                }
                index += 1
                continue
            }
            if inMultilineString {
                if escaped {
                    escaped = false
                    quoteRun = 0
                } else if byte == UInt8(ascii: "\\") {
                    escaped = true
                    quoteRun = 0
                } else if byte == UInt8(ascii: "\"") {
                    quoteRun += 1
                    if quoteRun == 3 {
                        inMultilineString = false
                        quoteRun = 0
                    }
                } else {
                    quoteRun = 0
                }
                previousByte = byte
                index += 1
                continue
            }
            if inString {
                if escaped {
                    escaped = false
                } else if byte == UInt8(ascii: "\\") {
                    escaped = true
                } else if byte == UInt8(ascii: "\"") || byte == UInt8(ascii: "\n") {
                    inString = false
                }
                previousByte = byte
                index += 1
                continue
            }

            if byte == UInt8(ascii: "/") {
                if index + 1 < bytes.count, bytes[index + 1] == UInt8(ascii: "/") {
                    inLineComment = true
                    previousByte = 0
                    index += 2
                    continue
                }
                if index + 1 < bytes.count, bytes[index + 1] == UInt8(ascii: "*") {
                    blockCommentDepth = 1
                    previousByte = 0
                    index += 2
                    continue
                }
            }
            if byte == UInt8(ascii: "\"") {
                if index + 2 < bytes.count, bytes[index + 1] == UInt8(ascii: "\""), bytes[index + 2] == UInt8(ascii: "\"") {
                    inMultilineString = true
                    quoteRun = 0
                    sawNonTriviaAtTopLevel = true
                    previousByte = 0
                    index += 3
                    continue
                }
                inString = true
                sawNonTriviaAtTopLevel = true
                previousByte = byte
                index += 1
                continue
            }

            switch byte {
            case UInt8(ascii: "{"):
                braceDepth += 1
                sawNonTriviaAtTopLevel = true
            case UInt8(ascii: "}"):
                if braceDepth > 0 {
                    braceDepth -= 1
                    if isAtTopLevel {
                        crossedBoundary = true
                        sawNonTriviaAtTopLevel = false
                    }
                }
            case UInt8(ascii: "("):
                parenDepth += 1
                sawNonTriviaAtTopLevel = true
            case UInt8(ascii: ")"):
                if parenDepth > 0 { parenDepth -= 1 }
            case UInt8(ascii: "["):
                bracketDepth += 1
                sawNonTriviaAtTopLevel = true
            case UInt8(ascii: "]"):
                if bracketDepth > 0 { bracketDepth -= 1 }
            case UInt8(ascii: "\n"), UInt8(ascii: "\r"), UInt8(ascii: ";"):
                if isAtTopLevel, sawNonTriviaAtTopLevel {
                    crossedBoundary = true
                    sawNonTriviaAtTopLevel = false
                }
            case UInt8(ascii: " "), UInt8(ascii: "\t"):
                break
            default:
                if isAtTopLevel {
                    sawNonTriviaAtTopLevel = true
                }
            }
            previousByte = byte
            index += 1
        }
        return crossedBoundary
    }
}

public func parseStreamingSnapshot(source original: String) -> StreamingParseSnapshot {
    if original.utf8.count > streamingMaximumSourceBytes {
        let rejected = EngineDiagnostics.Diagnostic(code: .unsupportedSyntax, position: .unknown, item: "source is too large")
        return StreamingParseSnapshot(
            completeItemCount: 0,
            completePrefixEndOffset: 0,
            hasIncompleteTail: false,
            declaredTopLevelNames: [],
            hasCompleteContentView: false,
            completePrefixSource: "",
            hardDiagnostics: [rejected]
        )
    }
    var source = original
    source.makeContiguousUTF8()
    let map = SourceMap(source: source)
    if let bracketOffset = source.withUTF8({ bytes -> Int32? in
        let openingBrackets = bytes.reduce(0) { $0 + ($1 == UInt8(ascii: "[") ? 1 : 0) }
        guard openingBrackets > 12 else { return nil }
        if squareBracketsStayWithinBudgetInOnePass(bytes) { return nil }
        return offsetExceedingSquareBracketBudgetByLexer(bytes)
    }) {
        let rejected = EngineDiagnostics.Diagnostic(
            code: .unsupportedSyntax,
            position: map.position(atUTF8Offset: bracketOffset),
            item: "square brackets are nested too deeply"
        )
        return StreamingParseSnapshot(
            completeItemCount: 0,
            completePrefixEndOffset: 0,
            hasIncompleteTail: false,
            declaredTopLevelNames: [],
            hasCompleteContentView: false,
            completePrefixSource: "",
            hardDiagnostics: [rejected]
        )
    }

    let tree = source.withUTF8 { Parser.parse(source: $0, maximumNestingLevel: streamingMaximumNestingLevel) }
    let items = Array(tree.statements)
    let totalBytes = source.utf8.count
    var completeItemCount = 0
    var completePrefixEndOffset = 0
    var declaredNames: [String] = []
    var hasCompleteContentView = false

    for (index, item) in items.enumerated() {
        if item.hasError {
            break
        }
        let isLast = index == items.count - 1
        let endOffset = item.endPositionBeforeTrailingTrivia.utf8Offset
        let fullEndOffset = item.endPosition.utf8Offset
        if isLast, !isCompleteTrailingItem(item, sourceUTF8: source.utf8, endOffset: endOffset, totalBytes: totalBytes) {
            break
        }
        completeItemCount += 1
        completePrefixEndOffset = fullEndOffset
        if let name = topLevelDeclarationName(of: item) {
            declaredNames.append(name)
            if name == "ContentView", case .decl(let decl) = item.item, decl.is(StructDeclSyntax.self) {
                hasCompleteContentView = true
            }
        }
    }

    let prefix = utf8Prefix(of: source, byteCount: completePrefixEndOffset)
    let tailHasContent = hasNonTriviaBytes(in: source.utf8, startingAt: completePrefixEndOffset)
    let hasIncompleteTail = completeItemCount < items.count || tailHasContent || tree.hasError
    return StreamingParseSnapshot(
        completeItemCount: completeItemCount,
        completePrefixEndOffset: completePrefixEndOffset,
        hasIncompleteTail: hasIncompleteTail,
        declaredTopLevelNames: declaredNames,
        hasCompleteContentView: hasCompleteContentView,
        completePrefixSource: prefix,
        hardDiagnostics: []
    )
}

private func isCompleteTrailingItem(
    _ item: CodeBlockItemSyntax,
    sourceUTF8: String.UTF8View,
    endOffset: Int,
    totalBytes: Int
) -> Bool {
    if let lastToken = item.lastToken(viewMode: .sourceAccurate), lastToken.tokenKind == .rightBrace {
        return true
    }
    guard endOffset < totalBytes else { return false }
    let startIdx = sourceUTF8.index(sourceUTF8.startIndex, offsetBy: endOffset)
    for byte in sourceUTF8[startIdx...] {
        if byte == UInt8(ascii: "\n") || byte == UInt8(ascii: "\r") || byte == UInt8(ascii: ";") {
            return true
        }
    }
    return false
}

private func topLevelDeclarationName(of item: CodeBlockItemSyntax) -> String? {
    guard case .decl(let decl) = item.item else { return nil }
    if let s = decl.as(StructDeclSyntax.self) { return s.name.text }
    if let e = decl.as(EnumDeclSyntax.self) { return e.name.text }
    if let c = decl.as(ClassDeclSyntax.self) { return c.name.text }
    if let p = decl.as(ProtocolDeclSyntax.self) { return p.name.text }
    if let f = decl.as(FunctionDeclSyntax.self) { return f.name.text }
    return nil
}

private func utf8Prefix(of source: String, byteCount: Int) -> String {
    guard byteCount > 0 else { return "" }
    if byteCount >= source.utf8.count { return source }
    let end = source.utf8.index(source.utf8.startIndex, offsetBy: byteCount)
    return String(source[..<end])
}

private func hasNonTriviaBytes(in utf8: String.UTF8View, startingAt offset: Int) -> Bool {
    guard offset < utf8.count else { return false }
    let start = utf8.index(utf8.startIndex, offsetBy: offset)
    for byte in utf8[start...] {
        if byte != UInt8(ascii: " ") && byte != UInt8(ascii: "\t") && byte != UInt8(ascii: "\n") && byte != UInt8(ascii: "\r") {
            return true
        }
    }
    return false
}
