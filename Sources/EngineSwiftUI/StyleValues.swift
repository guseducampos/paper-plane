import EngineBytecode
import EngineVM
import SwiftUI

private let colorGradientAPI = -13

extension ViewNode {
    @MainActor
    func values<Value>(_ index: Int, _ tokens: RenderContext, _ decode: (ViewArgument?, RenderContext) -> Value?) -> [Value]? {
        guard index < arguments.count, case .views(let nodes)? = arguments[index] else { return nil }
        return nodes.compactMap { decode(.view($0), tokens) }
    }
}

@MainActor
func specialStyle(_ node: ViewNode, _ tokens: RenderContext) -> AnyShapeStyle? {
    if let color = specialColor(node, tokens) { return AnyShapeStyle(color) }
    if node.api == hierarchicalStyleAPI { return hierarchicalStyle(node, tokens) }
    if node.api == styleOpacityAPI { return styleOpacity(node, tokens) }
    guard node.api == colorGradientAPI, let color = valueArgument_Color(node.argumentValue(0), tokens) else { return nil }
    return AnyShapeStyle(color.gradient)
}

let hierarchicalStyleAPI = -51
let styleOpacityAPI = -57

@MainActor
private func styleOpacity(_ node: ViewNode, _ tokens: RenderContext) -> AnyShapeStyle? {
    guard let root = valueArgument_AnyShapeStyleValue(node.argumentValue(0), tokens), let amount = node.double(1) else { return nil }
    return AnyShapeStyle(root.opacity(amount))
}

@MainActor
private func hierarchicalStyle(_ node: ViewNode, _ tokens: RenderContext) -> AnyShapeStyle? {
    guard let root = valueArgument_AnyShapeStyleValue(node.argumentValue(0), tokens), let level = node.int(1) else { return nil }
    switch level {
    case 1: return AnyShapeStyle(root.secondary)
    case 2: return AnyShapeStyle(root.tertiary)
    case 3: return AnyShapeStyle(root.quaternary)
    case 4: return AnyShapeStyle(root.quinary)
    default: return nil
    }
}

let systemColorAPI = -44

@MainActor
func specialColor(_ node: ViewNode, _ tokens: RenderContext) -> Color? {
    guard node.api == systemColorAPI, let index = node.int(0) else { return nil }
    return systemColor(index)
}

#if os(iOS)
import UIKit

@MainActor
func systemColor(_ index: Int) -> Color? {
    let colors: [UIColor] = [
        .systemBackground, .secondarySystemBackground, .tertiarySystemBackground,
        .systemGroupedBackground, .secondarySystemGroupedBackground, .tertiarySystemGroupedBackground,
        .label, .secondaryLabel, .tertiaryLabel, .quaternaryLabel,
        .systemFill, .secondarySystemFill, .tertiarySystemFill, .quaternarySystemFill,
        .placeholderText, .separator, .opaqueSeparator, .link,
        .systemGray, .systemGray2, .systemGray3, .systemGray4, .systemGray5, .systemGray6,
        .systemRed, .systemOrange, .systemYellow, .systemGreen, .systemMint, .systemTeal,
        .systemCyan, .systemBlue, .systemIndigo, .systemPurple, .systemPink, .systemBrown,
        .black, .white, .gray, .darkGray, .lightGray, .red, .green, .blue, .orange, .yellow,
        .purple, .brown, .cyan, .magenta, .clear,
    ]
    return colors.indices.contains(index) ? Color(uiColor: colors[index]) : nil
}
#else
@MainActor
func systemColor(_ index: Int) -> Color? {
    nil
}
#endif

let optionSetAPI = -14

func cappedLineLimit(_ limit: Int) -> Int {
    min(max(limit, 1), swiftUIMaximumLineLimit)
}

func safeSliderRange(_ range: ClosedRange<Double>, step: Double) -> ClosedRange<Double> {
    isSafeSliderStep(lower: range.lowerBound, upper: range.upperBound, step: step) ? range : 0...1
}

func safeSliderStep(_ range: ClosedRange<Double>, step: Double) -> Double {
    isSafeSliderStep(lower: range.lowerBound, upper: range.upperBound, step: step) ? step : 1
}

func cappedLineLimit(_ limits: ClosedRange<Int>) -> ClosedRange<Int> {
    let lower = cappedLineLimit(limits.lowerBound)
    return lower...max(lower, cappedLineLimit(limits.upperBound))
}
