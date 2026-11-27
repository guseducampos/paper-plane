import EngineBytecode
import Foundation

public struct NumberFormatDescription: Sendable, Equatable {
    public let kind: NumberFormatKind
    public let currencyCode: String
    public let precisionKind: NumberPrecisionKind
    public let lowerBound: Int
    public let upperBound: Int
    public let grouping: NumberGroupingCode
    public let sign: NumberSignCode
    public let notation: NumberNotationCode

    public init?(kind: Int, currencyCode: String, precisionKind: Int, lowerBound: Int, upperBound: Int, grouping: Int, sign: Int, notation: Int) {
        guard let kind = NumberFormatKind(rawValue: kind), let precisionKind = NumberPrecisionKind(rawValue: precisionKind),
              let grouping = NumberGroupingCode(rawValue: grouping), let sign = NumberSignCode(rawValue: sign),
              let notation = NumberNotationCode(rawValue: notation) else { return nil }
        guard precisionKind.isRange ? lowerBound <= upperBound : (0...maximumFormatPrecision).contains(lowerBound) else { return nil }
        guard kind != .currency || isEngineCurrencyCode(currencyCode) else { return nil }
        self.kind = kind
        self.currencyCode = currencyCode
        self.precisionKind = precisionKind
        self.lowerBound = lowerBound
        self.upperBound = upperBound
        self.grouping = grouping
        self.sign = sign
        self.notation = notation
    }

    var patternLength: Int {
        precisionKind.isRange ? min(max(upperBound, 0), foundationClampedPrecision) : lowerBound
    }

    var precision: NumberFormatStyleConfiguration.Precision? {
        switch precisionKind {
        case .automatic: nil
        case .fractionLength: .fractionLength(lowerBound)
        case .fractionRange: .fractionLength(lowerBound...upperBound)
        case .significantDigits: .significantDigits(lowerBound)
        case .significantRange: .significantDigits(lowerBound...upperBound)
        case .fractionHalfOpenRange: .fractionLength(lowerBound..<upperBound)
        case .significantHalfOpenRange: .significantDigits(lowerBound..<upperBound)
        }
    }
}

private let foundationClampedPrecision = 999

public protocol NumberFormatConsumer {
    associatedtype Output
    func format<Style: FormatStyle>(_ value: Style.FormatInput, with style: Style) -> Output
    where Style.FormatInput: Equatable, Style.FormatOutput == String
}

protocol ConfigurableNumberStyle: FormatStyle where FormatOutput == String, FormatInput: Equatable {
    func precision(_ p: NumberFormatStyleConfiguration.Precision) -> Self
    func grouping(_ group: NumberFormatStyleConfiguration.Grouping) -> Self
    func notation(_ notation: NumberFormatStyleConfiguration.Notation) -> Self
    func signDisplay(_ sign: NumberSignCode) -> Self
}

extension ConfigurableNumberStyle {
    func configured(by description: NumberFormatDescription) -> Self {
        var style = self
        if let precision = description.precision {
            style = style.precision(precision)
        }
        switch description.grouping {
        case .unset: break
        case .automatic: style = style.grouping(.automatic)
        case .never: style = style.grouping(.never)
        }
        switch description.notation {
        case .unset: break
        case .automatic: style = style.notation(.automatic)
        case .compactName: style = style.notation(.compactName)
        case .scientific: style = style.notation(.scientific)
        }
        return description.sign == .unset ? style : style.signDisplay(description.sign)
    }
}

private func numberSign(_ code: NumberSignCode) -> NumberFormatStyleConfiguration.SignDisplayStrategy {
    switch code {
    case .unset, .automatic: .automatic
    case .never: .never
    case .always: .always()
    }
}

private func currencySign(_ code: NumberSignCode) -> CurrencyFormatStyleConfiguration.SignDisplayStrategy {
    switch code {
    case .unset, .automatic: .automatic
    case .never: .never
    case .always: .always()
    }
}

extension IntegerFormatStyle<Int>: ConfigurableNumberStyle {
    func signDisplay(_ sign: NumberSignCode) -> Self { self.sign(strategy: numberSign(sign)) }
}

extension IntegerFormatStyle<Int>.Percent: ConfigurableNumberStyle {
    func signDisplay(_ sign: NumberSignCode) -> Self { self.sign(strategy: numberSign(sign)) }
}

extension IntegerFormatStyle<Int>.Currency: ConfigurableNumberStyle {
    func signDisplay(_ sign: NumberSignCode) -> Self { self.sign(strategy: currencySign(sign)) }
}

extension FloatingPointFormatStyle<Double>: ConfigurableNumberStyle {
    func signDisplay(_ sign: NumberSignCode) -> Self { self.sign(strategy: numberSign(sign)) }
}

extension FloatingPointFormatStyle<Double>.Percent: ConfigurableNumberStyle {
    func signDisplay(_ sign: NumberSignCode) -> Self { self.sign(strategy: numberSign(sign)) }
}

extension FloatingPointFormatStyle<Double>.Currency: ConfigurableNumberStyle {
    func signDisplay(_ sign: NumberSignCode) -> Self { self.sign(strategy: currencySign(sign)) }
}

extension NumberFormatDescription {
    public func format<Consumer: NumberFormatConsumer>(_ value: Int, into consumer: Consumer) -> Consumer.Output {
        switch kind {
        case .number: consumer.format(value, with: IntegerFormatStyle<Int>().configured(by: self))
        case .percent: consumer.format(value, with: IntegerFormatStyle<Int>.Percent().configured(by: self))
        case .currency: consumer.format(value, with: IntegerFormatStyle<Int>.Currency(code: currencyCode).configured(by: self))
        }
    }

    public func format<Consumer: NumberFormatConsumer>(_ value: Double, into consumer: Consumer) -> Consumer.Output {
        switch kind {
        case .number: consumer.format(value, with: FloatingPointFormatStyle<Double>().configured(by: self))
        case .percent: consumer.format(value, with: FloatingPointFormatStyle<Double>.Percent().configured(by: self))
        case .currency: consumer.format(value, with: FloatingPointFormatStyle<Double>.Currency(code: currencyCode).configured(by: self))
        }
    }
}

struct FormattedString: NumberFormatConsumer {
    typealias Output = String

    func format<Style: FormatStyle>(_ value: Style.FormatInput, with style: Style) -> String
    where Style.FormatInput: Equatable, Style.FormatOutput == String {
        style.format(value)
    }
}
