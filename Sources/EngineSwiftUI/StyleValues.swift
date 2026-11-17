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
    guard node.api == colorGradientAPI, let color = valueArgument_Color(node.argumentValue(0), tokens) else { return nil }
    return AnyShapeStyle(color.gradient)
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

func cappedLineLimit(_ limits: ClosedRange<Int>) -> ClosedRange<Int> {
    let lower = cappedLineLimit(limits.lowerBound)
    return lower...max(lower, cappedLineLimit(limits.upperBound))
}
