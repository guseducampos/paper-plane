import EngineVM
import Foundation
import SwiftUI

public struct DesignTokens: Sendable {
    public var fonts: [String: Font]
    public var colors: [String: Color]

    public init(fonts: [String: Font] = [:], colors: [String: Color] = [:]) {
        self.fonts = fonts
        self.colors = colors
    }

    func font(_ name: String) -> Font? {
        fonts[name]
    }

    func color(_ name: String) -> Color? {
        colors[name]
    }
}

struct RenderContext {
    let design: DesignTokens
    let perform: @MainActor (Int) -> Void

    func font(_ name: String) -> Font? {
        design.font(name)
    }

    func color(_ name: String) -> Color? {
        design.color(name)
    }
}

public struct InterpretedView: View {
    let node: ViewNode
    let tokens: RenderContext

    public init(node: ViewNode, tokens: DesignTokens = DesignTokens(), perform: @escaping @MainActor (Int) -> Void = { _ in }) {
        self.node = node
        self.tokens = RenderContext(design: tokens, perform: perform)
    }

    public var body: some View {
        SandboxedContent { NodeView(node: node, tokens: tokens) }
    }
}

@MainActor
public final class ProgramModel: ObservableObject {
    @Published public private(set) var node: ViewNode?
    private let performAction: @MainActor (Int) -> ViewNode?

    public init(node: ViewNode?, perform: @escaping @MainActor (Int) -> ViewNode?) {
        self.node = node
        performAction = perform
    }

    public func perform(_ action: Int) {
        if let updated = performAction(action) {
            node = updated
        }
    }
}

public struct ProgramView: View {
    @ObservedObject private var model: ProgramModel
    private let tokens: DesignTokens

    public init(model: ProgramModel, tokens: DesignTokens = DesignTokens()) {
        self.model = model
        self.tokens = tokens
    }

    public var body: some View {
        if let node = model.node {
            InterpretedView(node: node, tokens: tokens) { model.perform($0) }
        }
    }
}

public struct SandboxedContent<Content: View>: View {
    private let onBlockedLink: @MainActor (URL) -> Void
    private let content: Content

    public init(onBlockedLink: @escaping @MainActor (URL) -> Void = { _ in }, @ViewBuilder content: () -> Content) {
        self.onBlockedLink = onBlockedLink
        self.content = content()
    }

    public var body: some View {
        content.environment(\.openURL, OpenURLAction { url in
            onBlockedLink(url)
            return .discarded
        })
    }
}

struct NodeView: View {
    let node: ViewNode
    let tokens: RenderContext

    var body: some View {
        renderView(node, tokens)
    }
}

private let conditionalAPI = -3

struct SpecialView: View {
    let node: ViewNode
    let tokens: RenderContext

    var body: some View {
        if node.api != conditionalAPI {
            renderText(node, tokens)
        } else if node.int(0) == 0 {
            ChildViews(nodes: node.views(1), tokens: tokens)
        } else {
            ChildViews(nodes: node.views(1), tokens: tokens)
        }
    }
}

struct ChildViews: View {
    let nodes: [ViewNode]
    let tokens: RenderContext

    var body: some View {
        ForEach(nodes.indices, id: \.self) { index in
            NodeView(node: nodes[index], tokens: tokens)
        }
    }
}

private let interpolationAPI = -1
private let stringPartAPI = -2

extension ViewNode {
    func cgFloat(_ index: Int) -> CGFloat? {
        double(index).map { CGFloat($0) }
    }

    func key(_ index: Int) -> LocalizedStringKey? {
        guard index < arguments.count, let argument = arguments[index] else { return nil }
        switch argument {
        case .string(let value):
            return LocalizedStringKey(value)
        case .view(let parts) where parts.api == interpolationAPI:
            return parts.interpolatedKey()
        default:
            return nil
        }
    }

    private func interpolatedKey() -> LocalizedStringKey {
        var interpolation = LocalizedStringKey.StringInterpolation(literalCapacity: 0, interpolationCount: arguments.count)
        for argument in arguments {
            switch argument {
            case .string(let literal)?:
                interpolation.appendLiteral(literal)
            case .int(let value)?:
                interpolation.appendInterpolation(value)
            case .double(let value)?:
                interpolation.appendInterpolation(value)
            case .view(let part)? where part.api == stringPartAPI:
                interpolation.appendInterpolation(part.string(0) ?? "")
            default:
                break
            }
        }
        return LocalizedStringKey(stringInterpolation: interpolation)
    }
}
