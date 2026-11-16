import EngineVM
import SwiftUI

let dateTextAPI = -40
let datePickerAPI = -41

private let dateTextStyles: [Text.DateStyle] = [.time, .date, .relative, .offset, .timer]

struct DateText: View {
    let node: ViewNode

    var body: some View {
        let style = node.int(1) ?? 1
        Text(Date(timeIntervalSinceReferenceDate: node.double(0) ?? 0), style: dateTextStyles.indices.contains(style) ? dateTextStyles[style] : .date)
    }
}

struct DatePickerView: View {
    let node: ViewNode
    let tokens: RenderContext

    var body: some View {
        if let selection = tokens.dateBinding(node, 1) {
            picker(selection)
        }
    }

    private var components: DatePickerComponents {
        let bits = node.int(2) ?? 3
        var chosen: DatePickerComponents = []
        if bits & 1 != 0 { chosen.insert(.date) }
        if bits & 2 != 0 { chosen.insert(.hourAndMinute) }
        return chosen
    }

    private func date(_ index: Int) -> Date {
        Date(timeIntervalSinceReferenceDate: node.double(index) ?? 0)
    }

    @ViewBuilder
    private func picker(_ selection: Binding<Date>) -> some View {
        let label = ChildViews(nodes: node.views(0), tokens: tokens)
        switch (node.bool(3) == true, node.bool(5) == true) {
        case (true, true) where date(4) <= date(6):
            DatePicker(selection: selection, in: date(4)...date(6), displayedComponents: components) { label }
        case (true, false):
            DatePicker(selection: selection, in: date(4)..., displayedComponents: components) { label }
        case (false, true):
            DatePicker(selection: selection, in: ...date(6), displayedComponents: components) { label }
        default:
            DatePicker(selection: selection, displayedComponents: components) { label }
        }
    }
}
