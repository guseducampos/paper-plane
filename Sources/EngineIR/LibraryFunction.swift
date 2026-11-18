public enum LibraryFunction: UInt16, Sendable, CaseIterable {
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
}

extension LibraryFunction {
    public var mutatesFirstArgument: Bool {
        switch self {
        case .arrayShuffle, .arraySwapAt, .pathAppend, .pathAppendLines, .arrayAppendContents, .arrayRemoveFirst, .arrayRemoveLast, .arrayRemoveAtOffsets, .arrayMoveFromOffsets: true
        default: false
        }
    }
}

public let urlErrorCodeNames = [
    "unknown", "cancelled", "badURL", "timedOut", "unsupportedURL", "cannotFindHost", "cannotConnectToHost", "networkConnectionLost",
    "dnsLookupFailed", "httpTooManyRedirects", "resourceUnavailable", "notConnectedToInternet", "redirectToNonExistentLocation",
    "badServerResponse", "userCancelledAuthentication", "userAuthenticationRequired", "zeroByteResource", "cannotDecodeRawData",
    "cannotDecodeContentData", "cannotParseResponse", "appTransportSecurityRequiresSecureConnection", "dataLengthExceedsMaximum",
    "secureConnectionFailed", "serverCertificateUntrusted",
]
