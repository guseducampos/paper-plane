import EngineBytecode
import EngineVM
import SwiftUI

private let interpolatedDateStyles: [Text.DateStyle] = [.time, .date, .relative, .offset, .timer]

private struct AppendedToKey: NumberFormatConsumer {
    typealias Output = LocalizedStringKey.StringInterpolation

    let interpolation: LocalizedStringKey.StringInterpolation

    func format<Style: FormatStyle>(_ value: Style.FormatInput, with style: Style) -> LocalizedStringKey.StringInterpolation
    where Style.FormatInput: Equatable, Style.FormatOutput == String {
        var appended = interpolation
        appended.appendInterpolation(value, format: style)
        return appended
    }
}

extension ViewNode {
    private var numberFormat: NumberFormatDescription? {
        guard let kind = int(1), let precisionKind = int(3), let lower = int(4), let upper = int(5),
              let grouping = int(6), let sign = int(7), let notation = int(8) else { return nil }
        return NumberFormatDescription(
            kind: kind, currencyCode: string(2) ?? "", precisionKind: precisionKind, lowerBound: lower, upperBound: upper,
            grouping: grouping, sign: sign, notation: notation
        )
    }

    func appendFormattedNumber(to interpolation: inout LocalizedStringKey.StringInterpolation) {
        guard let format = numberFormat else { return }
        let consumer = AppendedToKey(interpolation: interpolation)
        switch arguments.first {
        case .int(let value)??:
            interpolation = format.format(value, into: consumer)
        case .double(let value)??:
            interpolation = format.format(value, into: consumer)
        default:
            break
        }
    }

    func appendFormattedDate(to interpolation: inout LocalizedStringKey.StringInterpolation) {
        guard let seconds = double(0) else { return }
        let codes = (1..<arguments.count).compactMap { int($0) }
        interpolation.appendInterpolation(Date(timeIntervalSinceReferenceDate: seconds), format: dateFieldFormatStyle(codes))
    }

    func appendDateStyle(to interpolation: inout LocalizedStringKey.StringInterpolation) {
        guard let seconds = double(0), let index = int(1), interpolatedDateStyles.indices.contains(index) else { return }
        interpolation.appendInterpolation(Date(timeIntervalSinceReferenceDate: seconds), style: interpolatedDateStyles[index])
    }
}
