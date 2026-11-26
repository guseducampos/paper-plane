import EngineBytecode
import Foundation

extension Machine {
    func performTextOperation(_ operation: LibraryOperation, _ registers: LibraryRegisters) -> TrapReason? {
        switch operation {
        case .parseInt:
            let text = registers.string(0)
            chargeWork(bytes: text.utf8.count)
            let value = Int(text)
            registers.resultRaw[0] = value == nil ? 0 : 1
            registers.resultRaw[1] = value ?? 0
        case .parseDouble:
            let text = registers.string(0)
            chargeWork(bytes: text.utf8.count)
            let value = Double(text)
            registers.resultRaw[0] = value == nil ? 0 : 1
            registers.resultRaw[1] = doubleBits(value ?? 0)
        case .format:
            return formatString(registers)
        case .containsText:
            let text = registers.string(0)
            let other = registers.string(1)
            chargeWork(bytes: text.utf8.count * max(other.utf8.count, 1))
            registers.resultRaw[0] = text.contains(other) ? 1 : 0
        case .containsCharacters:
            let text = registers.string(0)
            let other = registers.string(1)
            chargeWork(bytes: text.utf8.count * max(other.utf8.count, 1))
            registers.resultRaw[0] = containsSubsequence(text, other) ? 1 : 0
        case .localizedCaseInsensitiveContains:
            let text = registers.string(0)
            let other = registers.string(1)
            chargeWork(bytes: text.utf8.count * max(other.utf8.count, 1))
            registers.resultRaw[0] = text.localizedCaseInsensitiveContains(other) ? 1 : 0
        case .localizedStandardContains:
            let text = registers.string(0)
            let other = registers.string(1)
            chargeWork(bytes: text.utf8.count * max(other.utf8.count, 1))
            registers.resultRaw[0] = text.localizedStandardContains(other) ? 1 : 0
        case .capitalized:
            let text = registers.string(0)
            chargeWork(bytes: text.utf8.count)
            storeString(text.capitalized, into: registers.resultRefs)
        case .trimming:
            let text = registers.string(0)
            chargeWork(bytes: text.utf8.count)
            storeString(text.trimmingCharacters(in: characterSet(registers.raw[0])), into: registers.resultRefs)
        case .replacingOccurrences:
            return replaceOccurrences(registers)
        case .components:
            let text = registers.string(0)
            let separator = registers.string(1)
            chargeWork(bytes: text.utf8.count * max(separator.utf8.count, 1))
            guard (text.utf8.count + 1) * 64 <= remainingBytes() else { return .memoryLimitExceeded }
            storeStringArray(text.components(separatedBy: separator), into: registers.resultRefs)
        case .split:
            return splitString(registers)
        case .characterCount:
            let text = registers.string(0)
            chargeWork(bytes: text.utf8.count)
            registers.resultRaw[0] = text.count
        case .characterProperty:
            guard let character = registers.string(0).first, let property = CharacterProperty(rawValue: registers.raw[0]) else { return .invalidRange }
            registers.resultRaw[0] = characterHasProperty(character, property) ? 1 : 0
        case .characterNumber:
            guard let character = registers.string(0).first, let number = CharacterNumber(rawValue: registers.raw[0]) else { return .invalidRange }
            let value = characterNumber(character, number)
            registers.resultRaw[0] = value == nil ? 0 : 1
            registers.resultRaw[1] = value ?? 0
        case .splitCharacterRanges:
            return joinCharacterRanges(registers)
        case .checkSplitCount:
            return registers.raw[0] < 0 ? .negativeSplits : nil
        case .prefix, .suffix, .dropFirst, .dropLast:
            return sliceString(operation, registers)
        case .firstCharacter:
            storeOptionalString(registers.string(0).first.map(String.init), registers: registers)
        case .lastCharacter:
            storeOptionalString(registers.string(0).last.map(String.init), registers: registers)
        case .repeating:
            return repeatString(registers)
        case .characters:
            let text = registers.string(0)
            chargeWork(bytes: text.utf8.count)
            guard text.utf8.count * 64 <= remainingBytes() else { return .memoryLimitExceeded }
            storeStringArray(text.map(String.init), into: registers.resultRefs)
        case .joinedCharacters:
            let array = arrayPointer(registers.refs[0])
            var joined = ""
            if let elements = array.pointee.refs {
                for index in 0..<array.pointee.count {
                    joined += stringValue(elements[index])
                }
            }
            chargeWork(bytes: joined.utf8.count)
            storeString(joined, into: registers.resultRefs)
        default:
            return nil
        }
        return nil
    }

    private func splitString(_ registers: LibraryRegisters) -> TrapReason? {
        let text = registers.string(0)
        let separator = registers.string(1)
        let maxSplits = registers.raw[0]
        let omitsEmpty = registers.raw[1] != 0
        guard let first = separator.first else { return .invalidRange }
        let isCharacterSeparator = registers.raw[2] != 0 && separator.count == 1
        guard maxSplits >= 0 || !isCharacterSeparator else { return .negativeSplits }
        chargeWork(bytes: text.utf8.count * separator.utf8.count)
        guard (text.utf8.count + 1) * 64 <= remainingBytes() else { return .memoryLimitExceeded }
        let parts = isCharacterSeparator
            ? text.split(separator: first, maxSplits: maxSplits, omittingEmptySubsequences: omitsEmpty)
            : text.split(separator: separator, maxSplits: maxSplits, omittingEmptySubsequences: omitsEmpty)
        storeStringArray(parts.map(String.init), into: registers.resultRefs)
        return nil
    }

    private func joinCharacterRanges(_ registers: LibraryRegisters) -> TrapReason? {
        let characters = arrayPointer(registers.refs[0])
        let bounds = arrayPointer(registers.refs[1])
        let count = characters.pointee.count
        let boundCount = bounds.pointee.count
        guard boundCount % 2 == 0 else { return .invalidRange }
        guard boundCount == 0 || bounds.pointee.raw != nil else { return .invalidRange }
        var ranges: [Range<Int>] = []
        ranges.reserveCapacity(boundCount / 2)
        var bytes = 0
        for pair in stride(from: 0, to: boundCount, by: 2) {
            guard let raw = bounds.pointee.raw else { return .invalidRange }
            let start = raw[pair]
            let end = raw[pair + 1]
            guard start >= 0, start <= end, end <= count else { return .indexOutOfRange }
            ranges.append(start..<end)
            if let elements = characters.pointee.refs {
                for index in start..<end {
                    bytes += stringValue(elements[index]).utf8.count
                }
            }
        }
        chargeWork(bytes: bytes + boundCount)
        guard bytes + (ranges.count + 1) * 64 <= remainingBytes() else { return .memoryLimitExceeded }
        let parts = ranges.map { range -> String in
            var joined = ""
            if let elements = characters.pointee.refs {
                for index in range {
                    joined += stringValue(elements[index])
                }
            }
            return joined
        }
        storeStringArray(parts, into: registers.resultRefs)
        return nil
    }

    private func sliceString(_ operation: LibraryOperation, _ registers: LibraryRegisters) -> TrapReason? {
        let text = registers.string(0)
        let length = registers.raw[0]
        guard length >= 0 else { return .negativeLength }
        chargeWork(bytes: text.utf8.count)
        let sliced: Substring
        switch operation {
        case .prefix: sliced = text.prefix(length)
        case .suffix: sliced = text.suffix(length)
        case .dropFirst: sliced = text.dropFirst(length)
        default: sliced = text.dropLast(length)
        }
        storeString(String(sliced), into: registers.resultRefs)
        return nil
    }

    private func repeatString(_ registers: LibraryRegisters) -> TrapReason? {
        let text = registers.string(0)
        let count = registers.raw[0]
        guard count >= 0 else { return .negativeCount }
        let size = text.utf8.count.multipliedReportingOverflow(by: count)
        guard !size.overflow, size.partialValue <= remainingBytes() else { return .memoryLimitExceeded }
        chargeWork(bytes: size.partialValue)
        storeString(String(repeating: text, count: count), into: registers.resultRefs)
        return nil
    }

    private func replaceOccurrences(_ registers: LibraryRegisters) -> TrapReason? {
        let text = registers.string(0)
        let target = registers.string(1)
        let replacement = registers.string(2)
        let growth = max(replacement.utf8.count - target.utf8.count, 0)
        let largest = text.utf8.count.addingReportingOverflow(text.utf8.count.multipliedReportingOverflow(by: growth).partialValue)
        guard !largest.overflow, largest.partialValue <= remainingBytes() else { return .memoryLimitExceeded }
        chargeWork(bytes: text.utf8.count * max(target.utf8.count, 1) + largest.partialValue)
        storeString(text.replacingOccurrences(of: target, with: replacement), into: registers.resultRefs)
        return nil
    }

    private func formatString(_ registers: LibraryRegisters) -> TrapReason? {
        let format = registers.string(0)
        var arguments: [any CVarArg] = []
        var rawIndex = 0
        var refIndex = 1
        for kind in formatArgumentKinds(format) {
            switch kind {
            case .integer:
                arguments.append(registers.raw[rawIndex])
                rawIndex += 1
            case .floating:
                arguments.append(registers.double(rawIndex))
                rawIndex += 1
            case .object:
                arguments.append(registers.string(refIndex))
                refIndex += 1
            }
        }
        let formatted = String(format: format, arguments: arguments)
        chargeWork(bytes: formatted.utf8.count)
        storeString(formatted, into: registers.resultRefs)
        return nil
    }
}

private func characterHasProperty(_ character: Character, _ property: CharacterProperty) -> Bool {
    switch property {
    case .isLetter: character.isLetter
    case .isNumber: character.isNumber
    case .isWholeNumber: character.isWholeNumber
    case .isWhitespace: character.isWhitespace
    case .isNewline: character.isNewline
    case .isPunctuation: character.isPunctuation
    case .isSymbol: character.isSymbol
    case .isMathSymbol: character.isMathSymbol
    case .isCurrencySymbol: character.isCurrencySymbol
    case .isUppercase: character.isUppercase
    case .isLowercase: character.isLowercase
    case .isCased: character.isCased
    case .isHexDigit: character.isHexDigit
    case .isASCII: character.isASCII
    }
}

private func characterNumber(_ character: Character, _ number: CharacterNumber) -> Int? {
    switch number {
    case .wholeNumberValue: character.wholeNumberValue
    case .hexDigitValue: character.hexDigitValue
    case .asciiValue: character.asciiValue.map(Int.init)
    }
}

private func characterSet(_ code: Int) -> CharacterSet {
    switch TrimmedCharacters(rawValue: code) {
    case .whitespaces: .whitespaces
    case .newlines: .newlines
    case .whitespacesAndNewlines, nil: .whitespacesAndNewlines
    }
}

private func containsSubsequence<C: BidirectionalCollection>(_ text: C, _ other: C) -> Bool where C.Element: Equatable {
    text.firstRange(of: other) != nil
}

enum FormatArgumentKind {
    case integer
    case floating
    case object
}

func formatArgumentKinds(_ format: String) -> [FormatArgumentKind] {
    var kinds: [FormatArgumentKind] = []
    var scalars = format.unicodeScalars.makeIterator()
    while let scalar = scalars.next() {
        guard scalar == "%" else { continue }
        while let next = scalars.next() {
            if next == "%" { break }
            if "diouxXc".unicodeScalars.contains(next) {
                kinds.append(.integer)
                break
            }
            if "fFeEgGaA".unicodeScalars.contains(next) {
                kinds.append(.floating)
                break
            }
            if next == "@" {
                kinds.append(.object)
                break
            }
        }
    }
    return kinds
}
