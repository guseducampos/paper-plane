import SwiftUI
import Charts

struct ContentView: View {
    @State private var on = true

    var body: some View {
        VStack(alignment: .leading) {
            Toggle("Switch", isOn: $on).tint(.purple)
            Toggle("Color", isOn: $on).tint(Color.secondary)
            Toggle("Accent", isOn: $on).tint(.accentColor)
            VStack(alignment: .leading) {
                Text("Tint Color secondary").foregroundStyle(.tint).tint(Color.secondary)
            }
            .foregroundStyle(.red)
            Chart {
                BarMark(x: .value("Kind", "a"), y: .value("Value", 3)).foregroundStyle(.secondary)
                BarMark(x: .value("Kind", "b"), y: .value("Value", 4)).foregroundStyle(.tint)
                BarMark(x: .value("Kind", "c"), y: .value("Value", 2)).foregroundStyle(Color.secondary)
            }
            .frame(height: 80)
        }
        .padding()
    }
}
