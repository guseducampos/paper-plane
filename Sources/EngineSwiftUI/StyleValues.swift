import EngineVM
import SwiftUI

private let colorGradientAPI = -13

extension ViewNode {
    @MainActor
    func colors(_ index: Int, _ tokens: RenderContext) -> [Color]? {
        guard index < arguments.count, case .views(let nodes)? = arguments[index] else { return nil }
        return nodes.compactMap { valueArgument_Color(.view($0), tokens) }
    }
}

@MainActor
func specialStyle(_ node: ViewNode, _ tokens: RenderContext) -> AnyShapeStyle? {
    guard node.api == colorGradientAPI, let color = valueArgument_Color(node.argumentValue(0), tokens) else { return nil }
    return AnyShapeStyle(color.gradient)
}

let optionSetAPI = -14
