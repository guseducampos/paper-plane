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
    case tangent
    case arcSine
    case arcCosine
    case arcTangent
    case hyperbolicSine
    case hyperbolicCosine
    case hyperbolicTangent
    case naturalLogarithm
    case binaryLogarithm
    case decimalLogarithm
    case exponential
    case binaryExponential
    case cubeRoot
    case arcTangent2
    case floatingModulo
    case hypotenuse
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
    case dateNow
    case dateSince1970
    case dateSinceNow
    case dateDistantPast
    case dateDistantFuture
    case dateIntervalSince1970
    case dateIntervalSinceNow
    case dateIntervalSince
    case dateAdding
    case dateDescription
    case timeZoneNamed
    case timeZoneFromOffset
    case calendarByAdding
    case calendarStartOfDay
    case calendarIsDateIn
    case calendarIsSameDay
    case calendarIsEqualTo
    case calendarComponent
    case calendarComponentsOf
    case calendarComponentsBetween
    case calendarDateFromComponents
    case calendarByAddingComponents
    case dateFormatted
    case dateFormattedStyles
    case dateFormattedFields
    case dateFormattedRelative
    case dateFormattedISO8601
    case checkDateRange
    case dateRowKey
    case startTask
    case cancelTask
    case taskIsCancelled
    case durationNanoseconds
    case dataFromString
    case stringFromData
    case stringDecodingData
    case jsonDecode
    case urlParse
    case urlHost
    case urlAppendingPath
    case urlAppendingQueryItems
    case headerSet
    case networkStart
    case networkFinish
    case urlErrorDescription
    case jsonDecodeStart
    case jsonDecodeFinish
    case makeObject
    case objectsIdentical
    case environmentPush
    case environmentPop
    case environmentRead
    case urlHostEncoded
    case urlAppendingPathComponent
    case urlComponentsURL
    case urlComponentsString
    case urlComponentsHost
    case settingBox
    case checkCurrencyCode
    case checkFormatPrecision
    case colorsEqual
    case checkSliderStep
    case durationTime
    case rectNumber
    case rectIsEmpty
    case rectTransform
    case rectContainsPoint
    case rectEqual
    case geometryDescription
    case pathAppend
    case pathAppendLines
    case checkScrollOutsideBody
    case characterCount
    case characterProperty
    case characterNumber
    case splitCharacterRanges
    case checkSplitCount
    case jsonEncode
    case errorFallbackDescription
    case refuseErrorText
    case timerFireDate
    case cancelTimer
    case endAnimation
    case locationStart
    case locationFinish
    case lazyRowSite
    case lazyRowLeases
    case lazyRowGeneration
    case nativeNavigation
    case hostDataStart
    case hostDataFinish
    case hostActionStart
    case hostActionFinish
    case hostCallStart
    case gestureField
    case canvasTransform
    case canvasClip
    case canvasFill
    case canvasStroke
    case canvasStrokeStyle
    case canvasDrawText
}

public enum CharacterProperty: Int, Sendable, CaseIterable {
    case isLetter
    case isNumber
    case isWholeNumber
    case isWhitespace
    case isNewline
    case isPunctuation
    case isSymbol
    case isMathSymbol
    case isCurrencySymbol
    case isUppercase
    case isLowercase
    case isCased
    case isHexDigit
    case isASCII
}

public enum CharacterNumber: Int, Sendable, CaseIterable {
    case wholeNumberValue
    case hexDigitValue
    case asciiValue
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

public let maximumFormatPrecision = 10_000

public enum NumberPrecisionKind: Int, Sendable {
    case automatic
    case fractionLength
    case fractionRange
    case significantDigits
    case significantRange
    case fractionHalfOpenRange
    case significantHalfOpenRange

    public var isRange: Bool {
        switch self {
        case .automatic, .fractionLength, .significantDigits: false
        case .fractionRange, .significantRange, .fractionHalfOpenRange, .significantHalfOpenRange: true
        }
    }
}

public enum NumberGroupingCode: Int, Sendable, CaseIterable {
    case unset
    case automatic
    case never
}

public enum NumberSignCode: Int, Sendable, CaseIterable {
    case unset
    case automatic
    case never
    case always
}

public enum NumberNotationCode: Int, Sendable, CaseIterable {
    case unset
    case automatic
    case compactName
    case scientific
}

public enum RoundingRuleCode: Int, Sendable, CaseIterable {
    case toNearestOrAwayFromZero
    case toNearestOrEven
    case up
    case down
    case towardZero
    case awayFromZero
}

public let urlErrorCodes: [(name: String, code: Int)] = [
    ("unknown", -1), ("cancelled", -999), ("badURL", -1000), ("timedOut", -1001), ("unsupportedURL", -1002), ("cannotFindHost", -1003),
    ("cannotConnectToHost", -1004), ("networkConnectionLost", -1005), ("dnsLookupFailed", -1006), ("httpTooManyRedirects", -1007),
    ("resourceUnavailable", -1008), ("notConnectedToInternet", -1009), ("redirectToNonExistentLocation", -1010), ("badServerResponse", -1011),
    ("userCancelledAuthentication", -1012), ("userAuthenticationRequired", -1013), ("zeroByteResource", -1014), ("cannotDecodeRawData", -1015),
    ("cannotDecodeContentData", -1016), ("cannotParseResponse", -1017), ("appTransportSecurityRequiresSecureConnection", -1022),
    ("dataLengthExceedsMaximum", -1103), ("secureConnectionFailed", -1200), ("serverCertificateUntrusted", -1202),
]
