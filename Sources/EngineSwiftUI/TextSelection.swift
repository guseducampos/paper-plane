import EngineVM
import SwiftUI

let textSelectionAPI = -50

struct TextSelectionModifier: View {
    let node: ViewNode
    let tokens: RenderContext

    var body: some View {
        let receiver = renderView(node.view(0), tokens)
        if node.int(1) == 1 {
            receiver.textSelection(.enabled)
        } else {
            receiver.textSelection(.disabled)
        }
    }
}
