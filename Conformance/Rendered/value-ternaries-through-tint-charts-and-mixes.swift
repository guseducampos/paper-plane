import SwiftUI
import Charts

struct ContentView: View {
    @State private var on = true
    let flag = true
    let other = false

    var body: some View {
        VStack(alignment: .leading) {
            Toggle("Qualified first", isOn: $on).tint(flag ? Color.red : .blue)
            Toggle("Qualified last", isOn: $on).tint(other ? .blue : Color.red)
            Toggle("Implicit", isOn: $on).tint(flag ? .green : .orange)
            Toggle("Hierarchical leaf as a color", isOn: $on).tint(flag ? .secondary : Color.red)
            VStack(alignment: .leading) {
                Text("Accent first").foregroundStyle(other ? .accentColor : .red)
                Text("Nested mix").foregroundStyle(other ? .red : flag ? .secondary : .blue)
                Text("Qualified wins").foregroundStyle(flag ? .primary : other ? .red : Color.blue)
            }
            .foregroundStyle(.blue)
            Chart {
                BarMark(x: .value("Kind", "a"), y: .value("Value", 3)).foregroundStyle(flag ? .red : .secondary)
                BarMark(x: .value("Kind", "b"), y: .value("Value", 4)).foregroundStyle(other ? .red : .green)
            }
            .frame(height: 70)
        }
        .padding()
    }
}
