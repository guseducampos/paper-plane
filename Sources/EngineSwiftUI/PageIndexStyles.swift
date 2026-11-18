import EngineBytecode
import EngineVM
import SwiftUI

@MainActor
func pageIndexStyle(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    let base = renderView(node.view(0), tokens)
    #if os(iOS)
    let modes: [PageIndexViewStyle.BackgroundDisplayMode] = [.automatic, .always, .interactive, .never]
    let index = node.int(1) ?? 0
    let mode = modes.indices.contains(index) ? modes[index] : .automatic
    return AnyView(base.indexViewStyle(.page(backgroundDisplayMode: mode)))
    #else
    return AnyView(base)
    #endif
}
