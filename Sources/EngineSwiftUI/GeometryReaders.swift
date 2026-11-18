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
    let children = node.views(2)
    return AnyView(
        GeometryReader { proxy in
            let _ = reportGeometry(node, proxy.size, tokens)
            ChildViews(nodes: children, tokens: tokens)
        }
    )
}

@MainActor
private func reportGeometry(_ node: ViewNode, _ size: CGSize, _ tokens: RenderContext) {
    report(sanitizedGeometryDimension(size.width), to: node.doubleBinding(0), tokens)
    report(sanitizedGeometryDimension(size.height), to: node.doubleBinding(1), tokens)
}

@MainActor
private func report(_ value: Double, to binding: (id: Int, value: Double)?, _ tokens: RenderContext) {
    guard let binding else { return }
    let current: Double
    if case .double(let pending)? = tokens.pendingValue(binding.id) {
        current = pending
    } else {
        current = binding.value
    }
    guard current != value else { return }
    if let reportGeometry = tokens.reportGeometry {
        reportGeometry(binding.id, value)
    } else {
        tokens.write(binding.id, .double(value))
    }
}
