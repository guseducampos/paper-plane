import EngineBytecode
import EngineVM
import SwiftUI

private let scrollAnchors: [UnitPoint] = [.top, .bottom, .center, .leading, .trailing, .topLeading, .topTrailing, .bottomLeading, .bottomTrailing]

struct ProgramScrollReader: View {
    let node: ViewNode
    let tokens: RenderContext

    var body: some View {
        let request = node.int(0) ?? 0
        let kind = node.int(5) ?? 0
        let target: ElementID = node.bool(3) == true ? .text(node.string(2) ?? "", kind: kind) : .number(node.int(1) ?? 0, kind: kind)
        let anchor = node.int(4).flatMap { scrollAnchors.indices.contains($0) ? scrollAnchors[$0] : nil }
        ScrollViewReader { proxy in
            ChildViews(nodes: node.views(6), tokens: tokens)
                .onChange(of: request) {
                    proxy.scrollTo(target, anchor: anchor)
                }
        }
    }
}
