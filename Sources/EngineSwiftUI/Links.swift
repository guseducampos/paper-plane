import EngineVM
import Foundation
import SwiftUI

let programLinkAPI = -48

struct ProgramLink: View {
    let node: ViewNode
    let tokens: RenderContext

    var body: some View {
        if let address = node.string(1), let url = URL(string: address) {
            Link(destination: url) {
                ChildViews(nodes: node.views(0), tokens: tokens)
            }
        } else {
            ChildViews(nodes: node.views(0), tokens: tokens)
        }
    }
}
