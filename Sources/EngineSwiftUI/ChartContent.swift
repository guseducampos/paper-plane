import Charts
import EngineBytecode
import EngineVM
import SwiftUI

enum PlottableKind {
    case string
    case int
    case double
    case date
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
        if view(index).api == datePlottableViewAPI { return .date }
        return switch plottableParts(index)?.value {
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

    func plottable(_ index: Int, as type: Date.Type) -> PlottableValue<Date> {
        let part = view(index)
        guard part.api == datePlottableViewAPI else { return plottableValue(nil, Date(timeIntervalSinceReferenceDate: 0)) }
        let label = part.string(1) ?? ""
        let date = Date(timeIntervalSinceReferenceDate: part.double(2) ?? 0)
        let unitIndex = part.int(3) ?? -1
        guard chartDateUnits.indices.contains(unitIndex) else {
            return plottableValue((part.int(0) == 0, label, nil), date)
        }
        let unit = chartDateUnits[unitIndex]
        if part.int(0) == 0 {
            return .value(isolatedText(LocalizedStringKey(label)), date, unit: unit)
        }
        return .value(label, date, unit: unit)
    }

    private func plottableValue<Value: Plottable>(_ parts: (isKey: Bool, label: String, value: ViewArgument?)?, _ value: Value) -> PlottableValue<Value> {
        let label = parts?.label ?? ""
        if parts?.isKey == false {
            return .value(label, value)
        }
        return .value(isolatedText(LocalizedStringKey(label)), value)
    }
}

let chartDateUnits: [Calendar.Component] = [.second, .minute, .hour, .day, .weekOfYear, .month, .quarter, .year]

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

let chartDecorationAPI = chartDecorationViewAPI

@MainActor
func chartDecoration(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    let children = node.views(2)
    let base = renderView(node.view(0), tokens)
    if node.int(1) == 1 {
        return AnyView(base.chartOverlay { _ in ChildViews(nodes: children, tokens: tokens) })
    }
    return AnyView(base.chartBackground { _ in ChildViews(nodes: children, tokens: tokens) })
}

@MainActor
func chartScaleDomain(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    let base = renderView(node.view(0), tokens)
    let isY = node.int(1) == 1
    if node.int(2) == 1 {
        let domain = node.intRange(3) ?? 0...1
        return isY ? AnyView(base.chartYScale(domain: domain)) : AnyView(base.chartXScale(domain: domain))
    }
    if node.int(2) == 2 {
        let seconds = node.doubleRange(3) ?? 0...0
        let domain = Date(timeIntervalSinceReferenceDate: seconds.lowerBound)...Date(timeIntervalSinceReferenceDate: seconds.upperBound)
        return isY ? AnyView(base.chartYScale(domain: domain)) : AnyView(base.chartXScale(domain: domain))
    }
    let domain = node.doubleRange(3) ?? 0...1
    return isY ? AnyView(base.chartYScale(domain: domain)) : AnyView(base.chartXScale(domain: domain))
}

@MainActor
func chartSelection(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    let base = renderView(node.view(0), tokens)
    let isY = node.int(1) == 1
    if node.int(3) == 1, let selection = tokens.optionalDateBinding(node, 2) {
        return isY ? AnyView(base.chartYSelection(value: selection)) : AnyView(base.chartXSelection(value: selection))
    }
    if let selection = tokens.optionalIntBinding(node, 2) {
        return isY ? AnyView(base.chartYSelection(value: selection)) : AnyView(base.chartXSelection(value: selection))
    }
    if let selection = tokens.optionalDoubleBinding(node, 2) {
        return isY ? AnyView(base.chartYSelection(value: selection)) : AnyView(base.chartXSelection(value: selection))
    }
    return base
}

let axisMarksAPI = axisMarksViewAPI

private func axisMarkPosition(_ index: Int) -> AxisMarkPosition {
    switch index {
    case 1: .leading
    case 2: .trailing
    case 3: .top
    case 4: .bottom
    default: .automatic
    }
}

private func axisMarkValues(_ node: ViewNode) -> AxisMarkValues {
    switch node.int(5) ?? 0 {
    case 1:
        let unitIndex = node.int(3) ?? 0
        let unit = chartDateUnits.indices.contains(unitIndex) ? chartDateUnits[unitIndex] : .day
        let count = max(1, min(node.int(6) ?? 1, maximumAxisStrideCount))
        return .stride(by: unit, count: count)
    case 2:
        let step = max(1, node.int(6) ?? 1)
        return .stride(by: Double(step))
    case 3:
        let step = node.double(7) ?? 1
        return step.isFinite && step > 0 ? .stride(by: step) : .automatic
    default:
        let count = node.int(3) ?? -1
        return count < 0 ? .automatic : .automatic(desiredCount: count)
    }
}

private let firstListedAxisValue = 9

@AxisMarkBuilder
private func axisMarkParts(_ parts: Int, dateCodes: [Int]) -> some AxisMark {
    if parts & 0b0001 != 0 { AxisGridLine() }
    if parts & 0b0010 != 0 { AxisTick() }
    if parts & 0b0100 != 0 {
        if dateCodes.isEmpty {
            AxisValueLabel()
        } else {
            AxisValueLabel(format: dateFieldFormatStyle(dateCodes))
        }
    }
}

@MainActor
private func listedAxisMarks<Value: Plottable>(_ node: ViewNode, _ base: AnyView, _ values: [Value]) -> AnyView {
    let position = axisMarkPosition(node.int(2) ?? 0)
    let parts = node.int(4) ?? 0
    let dateCodes = node.integers(8) ?? []
    func apply<Marks: AxisContent>(_ marks: Marks) -> AnyView {
        node.int(1) == 1 ? AnyView(base.chartYAxis { marks }) : AnyView(base.chartXAxis { marks })
    }
    guard parts != 0 else { return apply(AxisMarks(position: position, values: values)) }
    return apply(AxisMarks(position: position, values: values) { _ in axisMarkParts(parts, dateCodes: dateCodes) })
}

@MainActor
func axisMarks(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    let base = renderView(node.view(0), tokens)
    let listed = firstListedAxisValue..<max(firstListedAxisValue, node.arguments.count)
    switch node.int(5) ?? 0 {
    case 4: return listedAxisMarks(node, base, listed.compactMap { node.int($0) })
    case 5: return listedAxisMarks(node, base, listed.compactMap { node.double($0) })
    case 6: return listedAxisMarks(node, base, listed.compactMap { node.string($0) })
    case 7: return listedAxisMarks(node, base, listed.compactMap { node.double($0).map(Date.init(timeIntervalSinceReferenceDate:)) })
    default: break
    }
    let vertical = node.int(1) == 1
    let position = axisMarkPosition(node.int(2) ?? 0)
    let values = axisMarkValues(node)
    let dateCodes = node.integers(8) ?? []
    func apply<Marks: AxisContent>(_ marks: Marks) -> AnyView {
        vertical ? AnyView(base.chartYAxis { marks }) : AnyView(base.chartXAxis { marks })
    }
    let parts = node.int(4) ?? 0
    if !dateCodes.isEmpty {
        let format = dateFieldFormatStyle(dateCodes)
        switch parts {
        case 0b1100: return apply(AxisMarks(position: position, values: values) { _ in AxisValueLabel(format: format) })
        case 0b1101: return apply(AxisMarks(position: position, values: values) { _ in AxisGridLine(); AxisValueLabel(format: format) })
        case 0b1110: return apply(AxisMarks(position: position, values: values) { _ in AxisTick(); AxisValueLabel(format: format) })
        case 0b1111: return apply(AxisMarks(position: position, values: values) { _ in AxisGridLine(); AxisTick(); AxisValueLabel(format: format) })
        default: break
        }
    }
    switch parts {
    case 0b1001: return apply(AxisMarks(position: position, values: values) { _ in AxisGridLine() })
    case 0b1010: return apply(AxisMarks(position: position, values: values) { _ in AxisTick() })
    case 0b1100: return apply(AxisMarks(position: position, values: values) { _ in AxisValueLabel() })
    case 0b1011: return apply(AxisMarks(position: position, values: values) { _ in AxisGridLine(); AxisTick() })
    case 0b1101: return apply(AxisMarks(position: position, values: values) { _ in AxisGridLine(); AxisValueLabel() })
    case 0b1110: return apply(AxisMarks(position: position, values: values) { _ in AxisTick(); AxisValueLabel() })
    case 0b1111: return apply(AxisMarks(position: position, values: values) { _ in AxisGridLine(); AxisTick(); AxisValueLabel() })
    case 0b1000: return apply(AxisMarks(position: position, values: values) { _ in })
    default: return apply(AxisMarks(position: position, values: values))
    }
}
