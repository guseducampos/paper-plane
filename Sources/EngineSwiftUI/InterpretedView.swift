import EngineVM
import Foundation
import SwiftUI

public struct InterpretedView: View {
    let node: ViewNode

    public init(node: ViewNode) {
        self.node = node
    }

    public var body: some View {
        renderView(node)
    }
}

struct ChildViews: View {
    let nodes: [ViewNode]

    var body: some View {
        ForEach(nodes.indices, id: \.self) { index in
            InterpretedView(node: nodes[index])
        }
    }
}

extension ViewNode {
    func cgFloat(_ index: Int) -> CGFloat? {
        double(index).map { CGFloat($0) }
    }
}
