import EngineVM
import SwiftUI

let toolbarBackgroundAPI = -49

struct ToolbarBackgroundModifier: View {
    let node: ViewNode
    let tokens: RenderContext

    var body: some View {
        let receiver = renderView(node.view(0), tokens)
        #if os(iOS)
        if tokens.usesNativeChrome, tokens.ownsNavigationStack {
            receiver.toolbarBackground(visibility, for: .navigationBar)
        } else {
            receiver
        }
        #else
        receiver
        #endif
    }

    private var visibility: Visibility {
        switch node.int(1) {
        case 1: .visible
        case 2: .hidden
        default: .automatic
        }
    }
}
