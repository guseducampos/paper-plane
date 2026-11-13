import SwiftUI
import Charts

struct ContentView: View {
    @State private var on = true

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Chart {
                BarMark(x: .value("Kind", "a"), y: .value("Value", 3)).foregroundStyle(.ultraThinMaterial)
                BarMark(x: .value("Kind", "b"), y: .value("Value", 4)).foregroundStyle(.foreground)
                BarMark(x: .value("Kind", "c"), y: .value("Value", 2)).foregroundStyle(.background)
                BarMark(x: .value("Kind", "d"), y: .value("Value", 5)).foregroundStyle(.selection)
                BarMark(x: .value("Kind", "e"), y: .value("Value", 1)).foregroundStyle(.fill)
                BarMark(x: .value("Kind", "f"), y: .value("Value", 2)).foregroundStyle(.link)
            }
            .frame(height: 80)
            Text("Material text").foregroundStyle(.thinMaterial)
            Text("Placeholder border").padding(3).border(.placeholder)
            Text("Material border").padding(3).border(.ultraThinMaterial, width: 3)
            Text("Tint border").padding(3).border(.tint, width: 2)
            Toggle("Hierarchical toggle", isOn: $on).foregroundStyle(.secondary)
            Toggle("Material toggle", isOn: $on).foregroundStyle(.regularMaterial)
            Text("Window foreground").foregroundStyle(.windowBackground)
            VStack {
                Text("Styled").padding(4).background(.background)
            }
            .backgroundStyle(.thickMaterial)
            VStack {
                Text("Tinted").padding(4).background(.background)
            }
            .backgroundStyle(.tint)
        }
        .padding()
    }
}
