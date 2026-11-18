import EngineBytecode
import EngineVM
import SwiftUI

let geometryReaderAPI = geometryReaderViewAPI
let maximumReportedGeometry = 1e9

func sanitizedGeometryDimension(_ value: CGFloat) -> Double {
    let number = Double(value)
    guard number.isFinite, number > 0 else { return 0 }
    return min(number, maximumReportedGeometry)
}

@MainActor
func engineGeometryReader(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    let children = node.views(3)
    return AnyView(
        GeometryReader { proxy in
            let _ = reportGeometry(node, proxy.size, tokens)
            ChildViews(nodes: children, tokens: tokens)
        }
    )
}

@MainActor
private func reportGeometry(_ node: ViewNode, _ size: CGSize, _ tokens: RenderContext) {
    report(.double(sanitizedGeometryDimension(size.width)), to: node.doubleBinding(0).map { ($0.id, .double($0.value)) }, tokens)
    report(.double(sanitizedGeometryDimension(size.height)), to: node.doubleBinding(1).map { ($0.id, .double($0.value)) }, tokens)
    report(.bool(true), to: node.boolBinding(2).map { ($0.id, .bool($0.value)) }, tokens)
}

@MainActor
private func report(_ value: ViewArgument, to binding: (id: Int, value: ViewArgument)?, _ tokens: RenderContext) {
    guard let binding else { return }
    let current = tokens.pendingValue(binding.id) ?? binding.value
    guard current != value else { return }
    if let reportGeometry = tokens.reportGeometry {
        reportGeometry(binding.id, value)
    } else {
        let write = tokens.write
        DispatchQueue.main.async { write(binding.id, value) }
    }
}
