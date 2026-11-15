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
            let text = registers.string(0)
            let separator = registers.string(1)
            guard !separator.isEmpty else { return .invalidRange }
            chargeWork(bytes: text.utf8.count * separator.utf8.count)
            guard (text.utf8.count + 1) * 64 <= remainingBytes() else { return .memoryLimitExceeded }
            storeStringArray(text.split(separator: separator).map(String.init), into: registers.resultRefs)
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
