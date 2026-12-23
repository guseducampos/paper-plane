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

extension LibraryFunction {
    public var hasSideEffect: Bool {
        switch self {
        case .randomInt, .randomDouble, .randomBool, .arrayShuffle, .requestAnimation, .requestPlainTransaction, .dateNow,
             .dateSinceNow, .dateIntervalSinceNow, .startTask, .cancelTask, .taskIsCancelled, .jsonDecode, .urlParse, .urlHost,
             .urlAppendingPath, .urlAppendingQueryItems, .networkStart, .networkFinish, .urlErrorDescription, .jsonDecodeStart,
             .jsonDecodeFinish, .makeObject, .objectsIdentical, .urlHostEncoded, .urlAppendingPathComponent, .urlComponentsURL,
             .urlComponentsString, .urlComponentsHost, .settingBox, .calendarIsDateIn, .dateFormattedRelative, .checkScrollOutsideBody, .jsonEncode, .refuseErrorText, .timerFireDate, .cancelTimer, .endAnimation,
             .locationStart, .locationFinish, .lazyRowSite, .lazyRowLeases, .lazyRowGeneration, .nativeNavigation,
             .hostDataStart, .hostDataFinish, .hostActionStart, .hostActionFinish, .hostCallStart,
             .gestureField:
            true
        case .parseInt, .parseDouble, .format, .containsText, .containsCharacters, .localizedCaseInsensitiveContains,
             .localizedStandardContains, .capitalized, .trimming, .replacingOccurrences, .components, .split, .prefix, .suffix,
             .dropFirst, .dropLast, .firstCharacter, .lastCharacter, .repeating, .characters, .joinedCharacters, .rounded,
             .truncatingRemainder, .power, .squareRoot, .floor, .ceil, .sine, .cosine,
             .tangent, .arcSine, .arcCosine, .arcTangent, .hyperbolicSine, .hyperbolicCosine, .hyperbolicTangent,
             .naturalLogarithm, .binaryLogarithm, .decimalLogarithm, .exponential, .binaryExponential, .cubeRoot,
             .arcTangent2, .floatingModulo, .hypotenuse, .isMultiple, .isNaN, .isFinite,
             .isInfinite, .arrayPrefix, .arraySuffix, .arrayDropFirst, .arrayDropLast, .arrayReversed, .arrayConcat,
             .arrayAppendContents, .arrayRepeating, .makeRange, .rangeCount, .rangeLowerBound, .rangeUpperBound, .checkStride,
             .strideOverflows, .arraySwapAt, .arrayRemoveFirst, .arrayRemoveLast, .rangeArray, .formatInteger, .formatDouble,
             .indexSetFromIntegers, .arrayRemoveAtOffsets, .arrayMoveFromOffsets, .trapDuplicateKeys, .findElement,
             .dateSince1970, .dateDistantPast, .dateDistantFuture, .dateIntervalSince1970, .dateIntervalSince, .dateAdding,
             .dateDescription, .timeZoneNamed, .timeZoneFromOffset, .calendarByAdding, .calendarStartOfDay,
             .calendarIsSameDay, .calendarIsEqualTo, .calendarComponent, .calendarComponentsOf, .calendarComponentsBetween,
             .calendarDateFromComponents, .calendarByAddingComponents, .dateFormatted, .dateFormattedStyles, .dateFormattedFields,
             .dateFormattedISO8601, .checkDateRange, .dateRowKey, .durationNanoseconds, .dataFromString,
             .stringFromData, .stringDecodingData, .headerSet, .environmentPush, .environmentPop, .environmentRead,
             .checkCurrencyCode, .checkFormatPrecision, .colorsEqual, .checkSliderStep, .durationTime, .rectNumber, .rectIsEmpty, .rectTransform,
             .rectContainsPoint, .rectEqual, .geometryDescription, .pathAppend, .pathAppendLines,
             .canvasTransform, .canvasClip, .canvasFill, .canvasStroke, .canvasStrokeStyle, .canvasDrawText,
             .characterCount, .characterProperty,
             .characterNumber, .splitCharacterRanges, .checkSplitCount, .errorFallbackDescription:
            false
        }
    }

    public var mutatesFirstArgument: Bool {
        switch self {
        case .arrayShuffle, .arraySwapAt, .pathAppend, .pathAppendLines, .canvasTransform, .canvasClip, .arrayAppendContents, .arrayRemoveFirst, .arrayRemoveLast, .arrayRemoveAtOffsets, .arrayMoveFromOffsets: true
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
