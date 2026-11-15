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
    guard node.api == colorGradientAPI, let color = valueArgument_Color(node.argumentValue(0), tokens) else { return nil }
    return AnyShapeStyle(color.gradient)
}

let optionSetAPI = -14
