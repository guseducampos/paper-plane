import EngineVM
import SwiftUI

let customLabelStyleAPI = -52
let labelTitlePartAPI = -53
let labelIconPartAPI = -54
let customButtonStyleAPI = -55
let buttonLabelPartAPI = -56

struct StyleParts {
    var title: AnyView?
    var icon: AnyView?
    var label: AnyView?
}

extension EnvironmentValues {
    @Entry var engineStyleParts = StyleParts()
}

struct EngineLabelStyle: LabelStyle {
    let body: ViewNode
    let tokens: RenderContext

    func makeBody(configuration: Configuration) -> some View {
        StyleBody(node: body, tokens: tokens, parts: StyleParts(title: AnyView(configuration.title), icon: AnyView(configuration.icon)))
    }
}

struct EngineButtonStyle: ButtonStyle {
    let normal: ViewNode
    let pressed: ViewNode
    let tokens: RenderContext

    func makeBody(configuration: Configuration) -> some View {
        StyleBody(node: configuration.isPressed ? pressed : normal, tokens: tokens, parts: StyleParts(label: AnyView(configuration.label)))
    }
}

struct StyleBody: View {
    let node: ViewNode
    let tokens: RenderContext
    let parts: StyleParts

    var body: some View {
        renderView(node, tokens).environment(\.engineStyleParts, parts)
    }
}

struct StylePart: View {
    let api: Int
    @Environment(\.engineStyleParts) private var parts

    var body: some View {
        switch api {
        case labelTitlePartAPI: parts.title
        case labelIconPartAPI: parts.icon
        default: parts.label
        }
    }
}

struct CustomStyleModifier: View {
    let node: ViewNode
    let tokens: RenderContext

    var body: some View {
        let receiver = renderView(node.view(0), tokens)
        if node.api == customButtonStyleAPI {
            receiver.buttonStyle(EngineButtonStyle(normal: node.view(1), pressed: node.view(2), tokens: tokens))
        } else {
            receiver.labelStyle(EngineLabelStyle(body: node.view(1), tokens: tokens))
        }
    }
}
