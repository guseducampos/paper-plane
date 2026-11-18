import Charts
import EngineVM
import SwiftUI

enum PlottableKind {
    case string
    case int
    case double
}

private let plottableAPI = -6
private let forEachChartAPI = -4
private let conditionalChartAPI = -3

extension ViewNode {
    private func plottableParts(_ index: Int) -> (isKey: Bool, label: String, value: ViewArgument?)? {
        let part = view(index)
        guard part.api == plottableAPI else { return nil }
        return (part.int(0) == 0, part.string(1) ?? "", part.arguments.count > 2 ? part.arguments[2] : nil)
    }

    func plottableKind(_ index: Int) -> PlottableKind {
        switch plottableParts(index)?.value {
        case .string?: .string
        case .int?: .int
        default: .double
        }
    }

    func plottable(_ index: Int, as type: String.Type) -> PlottableValue<String> {
        let parts = plottableParts(index)
        guard case .string(let value)? = parts?.value else { return plottableValue(parts, "") }
        return plottableValue(parts, value)
    }

    func plottable(_ index: Int, as type: Int.Type) -> PlottableValue<Int> {
        let parts = plottableParts(index)
        guard case .int(let value)? = parts?.value else { return plottableValue(parts, 0) }
        return plottableValue(parts, value)
    }

    func plottable(_ index: Int, as type: Double.Type) -> PlottableValue<Double> {
        let parts = plottableParts(index)
        guard case .double(let value)? = parts?.value else { return plottableValue(parts, 0) }
        return plottableValue(parts, value)
    }

    private func plottableValue<Value: Plottable>(_ parts: (isKey: Bool, label: String, value: ViewArgument?)?, _ value: Value) -> PlottableValue<Value> {
        let label = parts?.label ?? ""
        if parts?.isKey == false {
            return .value(label, value)
        }
        return .value(isolatedText(LocalizedStringKey(label)), value)
    }
}

struct ChartChildren: ChartContent {
    let nodes: [ViewNode]
    let tokens: RenderContext

    var body: some ChartContent {
        ForEach(nodes.indices, id: \.self) { index in
            renderChartContent(nodes[index], tokens)
        }
    }
}

struct SpecialChartContent: ChartContent {
    let node: ViewNode
    let tokens: RenderContext

    var body: some ChartContent {
        if node.api == forEachChartAPI {
            ForEach(node.views(0), id: \.elementID) { row in
                ChartChildren(nodes: row.views(1), tokens: tokens)
            }
        } else if node.api == conditionalChartAPI, node.int(0) == 0 {
            ChartChildren(nodes: node.views(1), tokens: tokens)
        } else if node.api == conditionalChartAPI {
            ChartChildren(nodes: node.views(1), tokens: tokens)
        } else {
            ChartChildren(nodes: [], tokens: tokens)
        }
    }
}

@MainActor
func specialChartContent(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    if node.api == chartLineStyleAPI {
        return AnyChartContent(renderChartContent(node.view(0), tokens).lineStyle(strokeStyle(node.view(1))))
    }
    return AnyChartContent(SpecialChartContent(node: node, tokens: tokens))
}

extension RenderContext {
    @MainActor @inline(never)
    func chart(_ view: AnyView) -> AnyView {
        guard !design.chartPalette.isEmpty else { return view }
        return AnyView(view.chartForegroundStyleScale(range: design.chartPalette))
    }
}

let chartDecorationAPI = -67

@MainActor
func chartDecoration(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    let children = node.views(2)
    let base = renderView(node.view(0), tokens)
    if node.int(1) == 1 {
        return AnyView(base.chartOverlay { _ in ChildViews(nodes: children, tokens: tokens) })
    }
    return AnyView(base.chartBackground { _ in ChildViews(nodes: children, tokens: tokens) })
}
