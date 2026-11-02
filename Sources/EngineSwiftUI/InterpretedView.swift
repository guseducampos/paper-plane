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

public struct InterpretedView: View {
    let node: ViewNode
    let tokens: DesignTokens

    public init(node: ViewNode, tokens: DesignTokens = DesignTokens()) {
        self.node = node
        self.tokens = tokens
    }

    public var body: some View {
        SandboxedContent { NodeView(node: node, tokens: tokens) }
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
    let tokens: DesignTokens

    var body: some View {
        renderView(node, tokens)
    }
}

struct ChildViews: View {
    let nodes: [ViewNode]
    let tokens: DesignTokens

    var body: some View {
        ForEach(nodes.indices, id: \.self) { index in
            NodeView(node: nodes[index], tokens: tokens)
        }
    }
}

extension ViewNode {
    func cgFloat(_ index: Int) -> CGFloat? {
        double(index).map { CGFloat($0) }
    }
}
