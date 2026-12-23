import EngineBytecode
import Foundation

private let bytesPerChargedStep = 256

struct LibraryRegisters {
    let resultRaw: UnsafeMutablePointer<Int>
    let resultRefs: UnsafeMutablePointer<Ref>
    let raw: UnsafeMutablePointer<Int>
    let refs: UnsafeMutablePointer<Ref>
    let place: UnsafeMutablePointer<Ref>

    func string(_ index: Int) -> String {
        stringValue(refs[index])
    }

    func double(_ index: Int) -> Double {
        doubleValue(raw[index])
    }
}

extension Machine {
    @inline(never)
    func performLibrary(
        _ instruction: Instruction,
        _ extended: Instruction,
        raw: UnsafeMutablePointer<Int>,
        refs: UnsafeMutablePointer<Ref>
    ) -> TrapReason? {
        let registers = LibraryRegisters(
            resultRaw: raw + Int(instruction.a),
            resultRefs: refs + Int(instruction.b),
            raw: raw + Int(instruction.c),
            refs: refs + Int(extended.b),
            place: refs + Int(extended.c)
        )
        guard let operation = LibraryOperation(rawValue: extended.a) else { return nil }
        let reason: TrapReason?
        switch operation {
        case .requestAnimation, .requestPlainTransaction, .endAnimation:
            return performTransactionOperation(operation, registers)
        case .nativeNavigation:
            return performNavigationOperation(registers)
        case .parseInt, .parseDouble, .format, .containsText, .containsCharacters,
             .localizedCaseInsensitiveContains, .localizedStandardContains, .capitalized,
             .trimming, .replacingOccurrences, .components, .split, .prefix, .suffix,
             .dropFirst, .dropLast, .firstCharacter, .lastCharacter, .repeating,
             .characters, .joinedCharacters, .characterCount, .characterProperty,
             .characterNumber, .splitCharacterRanges, .checkSplitCount:
            reason = performTextOperation(operation, registers)
        case .rounded, .truncatingRemainder, .power, .squareRoot, .floor, .ceil,
             .sine, .cosine, .tangent, .arcSine, .arcCosine, .arcTangent,
             .hyperbolicSine, .hyperbolicCosine, .hyperbolicTangent,
             .naturalLogarithm, .binaryLogarithm, .decimalLogarithm,
             .exponential, .binaryExponential, .cubeRoot, .arcTangent2,
             .floatingModulo, .hypotenuse, .isMultiple, .isNaN, .isFinite, .isInfinite,
             .randomInt, .randomDouble, .randomBool, .formatInteger, .formatDouble,
             .checkCurrencyCode, .checkFormatPrecision, .checkSliderStep, .durationTime:
            reason = performNumberOperation(operation, registers)
        case .arrayPrefix, .arraySuffix, .arrayDropFirst, .arrayDropLast, .arrayReversed,
             .arrayConcat, .arrayAppendContents, .arrayRepeating, .makeRange, .rangeCount,
             .rangeLowerBound, .rangeUpperBound, .checkStride, .strideOverflows,
             .arrayShuffle, .arraySwapAt, .arrayRemoveFirst, .arrayRemoveLast,
             .rangeArray, .indexSetFromIntegers, .arrayRemoveAtOffsets,
             .arrayMoveFromOffsets, .trapDuplicateKeys, .findElement:
            reason = performArrayOperation(operation, registers)
        case .startTask, .cancelTask, .taskIsCancelled, .durationNanoseconds:
            reason = performTaskOperation(operation, registers)
        case .dateNow, .dateSince1970, .dateSinceNow, .dateDistantPast, .dateDistantFuture,
             .dateIntervalSince1970, .dateIntervalSinceNow, .dateIntervalSince, .dateAdding,
             .dateDescription, .timeZoneNamed, .timeZoneFromOffset, .calendarByAdding,
             .calendarStartOfDay, .calendarIsDateIn, .calendarIsSameDay, .calendarIsEqualTo,
             .calendarComponent, .calendarComponentsOf, .calendarComponentsBetween,
             .calendarDateFromComponents, .calendarByAddingComponents, .dateFormatted,
             .dateFormattedStyles, .dateFormattedFields, .dateFormattedRelative,
             .dateFormattedISO8601, .checkDateRange, .dateRowKey:
            reason = performDateOperation(operation, registers)
        case .dataFromString, .stringFromData, .stringDecodingData, .jsonDecode,
             .jsonDecodeStart, .jsonDecodeFinish, .jsonEncode:
            reason = performJSONOperation(operation, registers)
        case .urlParse, .urlHost, .urlAppendingPath, .urlAppendingQueryItems, .headerSet,
             .networkStart, .networkFinish, .urlErrorDescription, .urlHostEncoded,
             .urlAppendingPathComponent, .urlComponentsURL, .urlComponentsString,
             .urlComponentsHost, .errorFallbackDescription, .refuseErrorText,
             .locationStart, .locationFinish, .hostDataStart, .hostDataFinish, .hostActionStart, .hostActionFinish,
             .hostCallStart:
            reason = performNetworkOperation(operation, registers)
        case .makeObject, .objectsIdentical, .environmentPush, .environmentPop, .environmentRead:
            reason = performObjectOperation(operation, registers)
        case .settingBox:
            reason = performSettingOperation(operation, registers)
        case .colorsEqual:
            reason = performColorOperation(operation, registers)
        case .rectNumber, .rectIsEmpty, .rectTransform, .rectContainsPoint, .rectEqual,
             .geometryDescription, .checkScrollOutsideBody:
            reason = performGeometryOperation(operation, registers)
        case .pathAppend, .pathAppendLines, .gestureField,
             .canvasTransform, .canvasClip, .canvasFill, .canvasStroke, .canvasStrokeStyle, .canvasDrawText:
            reason = performPathOperation(operation, registers)
        case .timerFireDate, .cancelTimer:
            reason = performTimerOperation(operation, registers)
        case .lazyRowSite, .lazyRowLeases, .lazyRowGeneration:
            reason = performLazyRowOperation(operation, registers)
        }
        if let reason { return reason }
        if stepsUsed >= limits.maximumSteps { return .stepLimitExceeded }
        return heap.isOverLimit ? .memoryLimitExceeded : nil
    }

    func chargeWork(bytes: Int) {
        sliceCharge += bytes / bytesPerChargedStep
    }

    func chargeCopy(of array: UnsafeMutablePointer<ArrayObject>) {
        sliceCharge += array.pointee.count * (Int(array.pointee.rawStride) + Int(array.pointee.refStride)) * 8 / bytesPerChargedStep
    }

    func storeString(_ value: String, into slot: UnsafeMutablePointer<Ref>) {
        let made = heap.makeString(value)
        heap.release(slot.pointee)
        slot.pointee = made
    }

    func storeStringArray(_ values: [String], into slot: UnsafeMutablePointer<Ref>) {
        let made = heap.makeArray(rawStride: 0, refStride: 1, capacity: values.count)
        let array = arrayPointer(made)
        if let elements = array.pointee.refs {
            for (index, value) in values.enumerated() {
                (elements + index).initialize(to: heap.makeString(value))
            }
        }
        array.pointee.count = values.count
        heap.release(slot.pointee)
        slot.pointee = made
    }

    func storeOptionalString(_ value: String?, registers: LibraryRegisters) {
        if let value {
            registers.resultRaw[0] = 1
            storeString(value, into: registers.resultRefs)
        } else {
            registers.resultRaw[0] = 0
            heap.release(registers.resultRefs[0])
            registers.resultRefs[0] = nil
        }
    }

    func remainingBytes() -> Int {
        max(heap.maximumBytes - heap.liveBytes - heap.chargedBytes, 0)
    }
}

@inline(__always)
func doubleValue(_ slot: Int) -> Double {
    Double(bitPattern: UInt64(bitPattern: Int64(slot)))
}

@inline(__always)
func doubleBits(_ value: Double) -> Int {
    Int(Int64(bitPattern: value.bitPattern))
}
