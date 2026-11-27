import EngineBytecode
import Foundation

extension Machine {
    func performNumberOperation(_ operation: LibraryOperation, _ registers: LibraryRegisters) -> TrapReason? {
        switch operation {
        case .checkCurrencyCode:
            let code = registers.string(0)
            guard isEngineCurrencyCode(code) else { return .invalidCurrencyCode }
            retain(registers.refs[0])
            heap.release(registers.resultRefs[0])
            registers.resultRefs[0] = registers.refs[0]
        case .checkFormatPrecision:
            guard registers.raw[0] >= 0 else { return .negativeFormatPrecision }
            guard registers.raw[0] <= maximumFormatPrecision else { return .formatPrecisionTooLarge }
            registers.resultRaw[0] = registers.raw[0]
        case .durationTime:
            let seconds = registers.double(0)
            guard seconds.isFinite, abs(seconds) <= maximumDurationSeconds, let pattern = durationPattern(registers.raw[1]) else { return .invalidNumericConversion }
            let text = Duration.seconds(seconds).formatted(.time(pattern: pattern))
            storeString(text, into: registers.resultRefs)
        case .checkSliderStep:
            let step = registers.double(2)
            guard isSafeSliderStep(lower: registers.double(0), upper: registers.double(1), step: step) else { return .invalidSliderStep }
            registers.resultRaw[0] = doubleBits(step)
        case .rounded:
            registers.resultRaw[0] = doubleBits(registers.double(0).rounded(roundingRule(registers.raw[1])))
        case .truncatingRemainder:
            registers.resultRaw[0] = doubleBits(registers.double(0).truncatingRemainder(dividingBy: registers.double(1)))
        case .power:
            registers.resultRaw[0] = doubleBits(Foundation.pow(registers.double(0), registers.double(1)))
        case .squareRoot:
            registers.resultRaw[0] = doubleBits(registers.double(0).squareRoot())
        case .floor:
            registers.resultRaw[0] = doubleBits(Foundation.floor(registers.double(0)))
        case .ceil:
            registers.resultRaw[0] = doubleBits(Foundation.ceil(registers.double(0)))
        case .sine:
            registers.resultRaw[0] = doubleBits(Foundation.sin(registers.double(0)))
        case .cosine:
            registers.resultRaw[0] = doubleBits(Foundation.cos(registers.double(0)))
        case .tangent:
            registers.resultRaw[0] = doubleBits(Foundation.tan(registers.double(0)))
        case .arcSine:
            registers.resultRaw[0] = doubleBits(Foundation.asin(registers.double(0)))
        case .arcCosine:
            registers.resultRaw[0] = doubleBits(Foundation.acos(registers.double(0)))
        case .arcTangent:
            registers.resultRaw[0] = doubleBits(Foundation.atan(registers.double(0)))
        case .hyperbolicSine:
            registers.resultRaw[0] = doubleBits(Foundation.sinh(registers.double(0)))
        case .hyperbolicCosine:
            registers.resultRaw[0] = doubleBits(Foundation.cosh(registers.double(0)))
        case .hyperbolicTangent:
            registers.resultRaw[0] = doubleBits(Foundation.tanh(registers.double(0)))
        case .naturalLogarithm:
            registers.resultRaw[0] = doubleBits(Foundation.log(registers.double(0)))
        case .binaryLogarithm:
            registers.resultRaw[0] = doubleBits(Foundation.log2(registers.double(0)))
        case .decimalLogarithm:
            registers.resultRaw[0] = doubleBits(Foundation.log10(registers.double(0)))
        case .exponential:
            registers.resultRaw[0] = doubleBits(Foundation.exp(registers.double(0)))
        case .binaryExponential:
            registers.resultRaw[0] = doubleBits(Foundation.exp2(registers.double(0)))
        case .cubeRoot:
            registers.resultRaw[0] = doubleBits(Foundation.cbrt(registers.double(0)))
        case .arcTangent2:
            registers.resultRaw[0] = doubleBits(Foundation.atan2(registers.double(0), registers.double(1)))
        case .floatingModulo:
            registers.resultRaw[0] = doubleBits(Foundation.fmod(registers.double(0), registers.double(1)))
        case .hypotenuse:
            registers.resultRaw[0] = doubleBits(Foundation.hypot(registers.double(0), registers.double(1)))
        case .isMultiple:
            registers.resultRaw[0] = registers.raw[0].isMultiple(of: registers.raw[1]) ? 1 : 0
        case .isNaN:
            registers.resultRaw[0] = registers.double(0).isNaN ? 1 : 0
        case .isFinite:
            registers.resultRaw[0] = registers.double(0).isFinite ? 1 : 0
        case .isInfinite:
            registers.resultRaw[0] = registers.double(0).isInfinite ? 1 : 0
        case .randomInt:
            return randomInteger(registers)
        case .randomDouble:
            return randomFloatingPoint(registers)
        case .randomBool:
            registers.resultRaw[0] = Bool.random() ? 1 : 0
        case .formatInteger:
            return formatNumber(registers, isInteger: true)
        case .formatDouble:
            return formatNumber(registers, isInteger: false)
        default:
            return nil
        }
        return nil
    }

    private func randomInteger(_ registers: LibraryRegisters) -> TrapReason? {
        let lower = registers.raw[0]
        let upper = registers.raw[1]
        if registers.raw[2] != 0 {
            guard lower <= upper else { return .invalidRange }
            registers.resultRaw[0] = Int.random(in: lower...upper)
        } else {
            guard lower < upper else { return .emptyRandomRange }
            registers.resultRaw[0] = Int.random(in: lower..<upper)
        }
        return nil
    }

    private func randomFloatingPoint(_ registers: LibraryRegisters) -> TrapReason? {
        let lower = registers.double(0)
        let upper = registers.double(1)
        guard !lower.isNaN, !upper.isNaN else { return .invalidRange }
        if registers.raw[2] != 0 {
            guard lower <= upper else { return .invalidRange }
            guard (upper - lower).isFinite else { return .infiniteRandomRange }
            registers.resultRaw[0] = doubleBits(Double.random(in: lower...upper))
        } else {
            guard lower < upper else { return .emptyRandomRange }
            guard (upper - lower).isFinite else { return .infiniteRandomRange }
            registers.resultRaw[0] = doubleBits(Double.random(in: lower..<upper))
        }
        return nil
    }

    private func formatNumber(_ registers: LibraryRegisters, isInteger: Bool) -> TrapReason? {
        guard let description = NumberFormatDescription(
            kind: registers.raw[1], currencyCode: registers.string(0), precisionKind: registers.raw[2],
            lowerBound: registers.raw[3], upperBound: registers.raw[4],
            grouping: registers.raw[5], sign: registers.raw[6], notation: registers.raw[7]
        ) else { return .invalidRange }
        let text = isInteger
            ? description.format(registers.raw[0], into: FormattedString())
            : description.format(registers.double(0), into: FormattedString())
        network.sliceCharge += description.patternLength + text.utf8.count
        storeString(text, into: registers.resultRefs)
        return nil
    }
}

private func roundingRule(_ code: Int) -> FloatingPointRoundingRule {
    switch RoundingRuleCode(rawValue: code) {
    case .toNearestOrEven: .toNearestOrEven
    case .up: .up
    case .down: .down
    case .towardZero: .towardZero
    case .awayFromZero: .awayFromZero
    case .toNearestOrAwayFromZero, nil: .toNearestOrAwayFromZero
    }
}

func isEngineCurrencyCode(_ code: String) -> Bool {
    code.unicodeScalars.count == 3 && code.unicodeScalars.allSatisfy { ("A"..."Z").contains($0) }
}

private let maximumDurationSeconds = 1e9

private func durationPattern(_ index: Int) -> Duration.TimeFormatStyle.Pattern? {
    switch index {
    case 0: .minuteSecond
    case 1: .hourMinute
    case 2: .hourMinuteSecond
    default: nil
    }
}
