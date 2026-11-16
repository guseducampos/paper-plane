public enum LibraryOperation: UInt16, Sendable, CaseIterable {
    case parseInt
    case parseDouble
    case format
    case containsText
    case containsCharacters
    case localizedCaseInsensitiveContains
    case localizedStandardContains
    case capitalized
    case trimming
    case replacingOccurrences
    case components
    case split
    case prefix
    case suffix
    case dropFirst
    case dropLast
    case firstCharacter
    case lastCharacter
    case repeating
    case characters
    case joinedCharacters
    case rounded
    case truncatingRemainder
    case power
    case squareRoot
    case floor
    case ceil
    case sine
    case cosine
    case isMultiple
    case isNaN
    case isFinite
    case isInfinite
    case randomInt
    case randomDouble
    case randomBool
    case arrayPrefix
    case arraySuffix
    case arrayDropFirst
    case arrayDropLast
    case arrayReversed
    case arrayConcat
    case arrayAppendContents
    case arrayRepeating
    case makeRange
    case rangeCount
    case rangeLowerBound
    case rangeUpperBound
    case checkStride
    case strideOverflows
    case arrayShuffle
    case arraySwapAt
    case arrayRemoveFirst
    case arrayRemoveLast
    case rangeArray
    case formatInteger
    case formatDouble
    case requestAnimation
    case requestPlainTransaction
    case indexSetFromIntegers
    case arrayRemoveAtOffsets
    case arrayMoveFromOffsets
    case trapDuplicateKeys
    case findElement
}

public enum TrimmedCharacters: Int, Sendable, CaseIterable {
    case whitespaces
    case whitespacesAndNewlines
    case newlines
}

public enum NumberFormatKind: Int, Sendable {
    case number
    case percent
    case currency
}

public enum FractionPrecision: Int, Sendable {
    case automatic
    case fractionLength
    case fractionRange
}

public enum RoundingRuleCode: Int, Sendable, CaseIterable {
    case toNearestOrAwayFromZero
    case toNearestOrEven
    case up
    case down
    case towardZero
    case awayFromZero
}
