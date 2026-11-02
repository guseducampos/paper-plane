import EngineVM
import Foundation
import SwiftUI

public struct InterpretedView: View {
    let node: ViewNode

    public init(node: ViewNode) {
        self.node = node
    }

    public var body: some View {
        SandboxedContent { NodeView(node: node) }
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

    var body: some View {
        renderView(node)
    }
}

struct ChildViews: View {
    let nodes: [ViewNode]

    var body: some View {
        ForEach(nodes.indices, id: \.self) { index in
            NodeView(node: nodes[index])
        }
    }
}

extension ViewNode {
    func cgFloat(_ index: Int) -> CGFloat? {
        double(index).map { CGFloat($0) }
    }
}
