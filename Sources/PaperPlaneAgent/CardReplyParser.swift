enum CardReplyPart: Equatable {
    case prose(String)
    case cardStarted
    case code(String)
    case cardEnded
}

struct CardReplyParser {
    private enum Place {
        case prose
        case card(fence: Int)
        case otherCode(fence: Int)
    }

    private var place = Place.prose
    private var line = ""
    private var isLineCommitted = false
    private var hasSeenCard = false

    mutating func feed(_ chunk: String) -> [CardReplyPart] {
        var parts: [CardReplyPart] = []
        for character in chunk {
            if character.isNewline {
                parts += endLine(character)
            } else {
                parts += extendLine(character)
            }
        }
        return joined(parts)
    }

    mutating func finish() -> [CardReplyPart] {
        var parts: [CardReplyPart] = []
        if !line.isEmpty { parts += endLine(nil) }
        if case .card = place { parts.append(.cardEnded) }
        place = .prose
        return joined(parts)
    }

    private mutating func extendLine(_ character: Character) -> [CardReplyPart] {
        if isLineCommitted { return [.prose(String(character))] }
        line.append(character)
        if case .card = place { return [] }
        guard !couldBeAFence(line) else { return [] }
        isLineCommitted = true
        defer { line = "" }
        return [.prose(line)]
    }

    private mutating func endLine(_ newline: Character?) -> [CardReplyPart] {
        defer {
            line = ""
            isLineCommitted = false
        }
        let ending = newline.map(String.init) ?? ""
        if isLineCommitted { return [.prose(ending)] }
        let fence = CardFence(line)
        switch place {
        case .card(let opening):
            if let fence, fence.closes(opening) {
                place = .prose
                return [.cardEnded]
            }
            return [.code(line + ending)]
        case .otherCode(let opening):
            if let fence, fence.closes(opening) { place = .prose }
            return [.prose(line + ending)]
        case .prose:
            guard let fence else { return [.prose(line + ending)] }
            if fence.opensACard, !hasSeenCard {
                hasSeenCard = true
                place = .card(fence: fence.length)
                return [.cardStarted]
            }
            place = .otherCode(fence: fence.length)
            return [.prose(line + ending)]
        }
    }

    private func couldBeAFence(_ text: String) -> Bool {
        let written = text.drop { $0 == " " }
        return written.isEmpty || written.prefix(3).allSatisfy { $0 == "`" }
    }

    private func joined(_ parts: [CardReplyPart]) -> [CardReplyPart] {
        var result: [CardReplyPart] = []
        for part in parts {
            switch (result.last, part) {
            case (.prose(var text)?, .prose(let next)):
                result.removeLast()
                text += next
                result.append(.prose(text))
            case (.code(var text)?, .code(let next)):
                result.removeLast()
                text += next
                result.append(.code(text))
            default:
                result.append(part)
            }
        }
        return result.filter { $0 != .prose("") && $0 != .code("") }
    }
}

private struct CardFence {
    let length: Int
    let info: [Substring]

    init?(_ line: String) {
        let written = line.drop { $0 == " " }
        length = written.prefix { $0 == "`" }.count
        guard length >= 3 else { return nil }
        let rest = written.dropFirst(length)
        guard !rest.contains("`") else { return nil }
        info = rest.split(whereSeparator: \.isWhitespace)
    }

    var opensACard: Bool {
        info.count == 2 && info[0].lowercased() == "swift" && info[1].lowercased() == "card"
    }

    func closes(_ opening: Int) -> Bool {
        info.isEmpty && length >= opening
    }
}
