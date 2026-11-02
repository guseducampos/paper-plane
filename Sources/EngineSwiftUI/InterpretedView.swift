import EngineVM
import SwiftUI

public struct InterpretedView: View {
    let node: ViewNode

    public init(node: ViewNode) {
        self.node = node
    }

    public var body: some View {
        switch node {
        case .localizedText(let key):
            Text(LocalizedStringKey(key))
        case .verbatimText(let value):
            Text(verbatim: value)
        case .verticalStack(let children):
            VStack {
                ForEach(children.indices, id: \.self) { index in
                    InterpretedView(node: children[index])
                }
            }
        }
    }
}
