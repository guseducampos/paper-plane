import EngineVM
import SwiftUI

let formattedFieldAPI = -39

extension ViewNode {
    public var isFormattedField: Bool {
        api == formattedFieldAPI
    }
}

private enum FieldStyleKind: Int {
    case number
    case percent
    case currency
}

struct FormattedField: View {
    let node: ViewNode
    let tokens: RenderContext

    var body: some View {
        if let value = tokens.intBinding(node, 2) {
            integerField(value)
        } else if let value = tokens.doubleBinding(node, 2) {
            doubleField(value)
        } else if let value = tokens.optionalIntBinding(node, 2) {
            optionalIntegerField(value)
        } else if let value = tokens.optionalDoubleBinding(node, 2) {
            optionalDoubleField(value)
        }
    }

    private var kind: FieldStyleKind {
        FieldStyleKind(rawValue: node.int(3) ?? 0) ?? .number
    }

    private var currencyCode: String {
        node.string(4) ?? ""
    }

    private var precision: NumberFormatStyleConfiguration.Precision? {
        let minimum = node.int(6) ?? 0
        let maximum = node.int(7) ?? 0
        switch node.int(5) {
        case 1: return .fractionLength(minimum)
        case 2 where minimum <= maximum: return .fractionLength(minimum...maximum)
        default: return nil
        }
    }

    @ViewBuilder
    private func integerField(_ value: Binding<Int>) -> some View {
        switch kind {
        case .number:
            let style = IntegerFormatStyle<Int>()
            field(value, precision.map { style.precision($0) } ?? style)
        case .percent:
            let style = IntegerFormatStyle<Int>.Percent()
            field(value, precision.map { style.precision($0) } ?? style)
        case .currency:
            let style = IntegerFormatStyle<Int>.Currency(code: currencyCode)
            field(value, precision.map { style.precision($0) } ?? style)
        }
    }

    @ViewBuilder
    private func doubleField(_ value: Binding<Double>) -> some View {
        switch kind {
        case .number:
            let style = FloatingPointFormatStyle<Double>()
            field(value, precision.map { style.precision($0) } ?? style)
        case .percent:
            let style = FloatingPointFormatStyle<Double>.Percent()
            field(value, precision.map { style.precision($0) } ?? style)
        case .currency:
            let style = FloatingPointFormatStyle<Double>.Currency(code: currencyCode)
            field(value, precision.map { style.precision($0) } ?? style)
        }
    }

    @ViewBuilder
    private func optionalIntegerField(_ value: Binding<Int?>) -> some View {
        switch kind {
        case .number:
            let style = IntegerFormatStyle<Int>()
            optionalField(value, precision.map { style.precision($0) } ?? style)
        case .percent:
            let style = IntegerFormatStyle<Int>.Percent()
            optionalField(value, precision.map { style.precision($0) } ?? style)
        case .currency:
            let style = IntegerFormatStyle<Int>.Currency(code: currencyCode)
            optionalField(value, precision.map { style.precision($0) } ?? style)
        }
    }

    @ViewBuilder
    private func optionalDoubleField(_ value: Binding<Double?>) -> some View {
        switch kind {
        case .number:
            let style = FloatingPointFormatStyle<Double>()
            optionalField(value, precision.map { style.precision($0) } ?? style)
        case .percent:
            let style = FloatingPointFormatStyle<Double>.Percent()
            optionalField(value, precision.map { style.precision($0) } ?? style)
        case .currency:
            let style = FloatingPointFormatStyle<Double>.Currency(code: currencyCode)
            optionalField(value, precision.map { style.precision($0) } ?? style)
        }
    }

    @ViewBuilder
    private func optionalField<F: ParseableFormatStyle>(_ value: Binding<F.FormatInput?>, _ format: F) -> some View where F.FormatOutput == String {
        if node.int(0) == 1, let key = node.key(1, tokens) {
            TextField(value: value, format: format) { isolatedText(key) }
        } else {
            TextField(node.string(1) ?? "", value: value, format: format)
        }
    }

    @ViewBuilder
    private func field<F: ParseableFormatStyle>(_ value: Binding<F.FormatInput>, _ format: F) -> some View where F.FormatOutput == String {
        if node.int(0) == 1, let key = node.key(1, tokens) {
            TextField(value: value, format: format) { isolatedText(key) }
        } else {
            TextField(node.string(1) ?? "", value: value, format: format)
        }
    }
}
