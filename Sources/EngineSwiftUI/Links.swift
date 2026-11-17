import EngineVM
import Foundation
import SwiftUI

let programLinkAPI = -48

struct ProgramLink: View {
    let node: ViewNode
    let tokens: RenderContext

    var body: some View {
        if let address = node.string(1), let url = URL(string: address) {
            link(to: url)
        } else {
            ChildViews(nodes: node.views(0), tokens: tokens)
        }
    }

    @ViewBuilder
    private func link(to url: URL) -> some View {
        #if os(iOS)
        let handOff = tokens.sandboxOpenURL ?? discardingOpenURL
        Button {
            handOff(url)
        } label: {
            ChildViews(nodes: node.views(0), tokens: tokens)
        }
        .accessibilityRemoveTraits(.isButton)
        .accessibilityAddTraits(.isLink)
        #else
        Link(destination: url) {
            ChildViews(nodes: node.views(0), tokens: tokens)
        }
        #endif
    }
}
