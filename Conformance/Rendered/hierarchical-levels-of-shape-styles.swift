import SwiftUI
import Charts

struct ContentView: View {
    @State private var on = true

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Chart {
                BarMark(x: .value("Kind", "a"), y: .value("Value", 3)).foregroundStyle(.tint.secondary)
                BarMark(x: .value("Kind", "b"), y: .value("Value", 4)).foregroundStyle(.pink.gradient)
                BarMark(x: .value("Kind", "c"), y: .value("Value", 2)).foregroundStyle(.foreground.tertiary)
                BarMark(x: .value("Kind", "d"), y: .value("Value", 5)).foregroundStyle(.blue.quaternary)
            }
            .frame(height: 80)
            Text("Secondary background").padding(4).background(.background.secondary)
            Text("Card").padding(6).background(.background.secondary, in: RoundedRectangle(cornerRadius: 12))
            Text("Rounded rect").padding(6).background(.tint.tertiary, in: .rect(cornerRadius: 8))
            Text("Foreground").foregroundStyle(.tint.secondary)
            Text("Gradient").foregroundStyle(.orange.gradient)
            Text("Quinary border").padding(3).border(.foreground.quinary, width: 3)
            Circle().fill(.green.secondary).frame(width: 24, height: 24)
            Capsule().strokeBorder(.red.tertiary, lineWidth: 3).frame(width: 60, height: 20)
            Toggle("Toggle", isOn: $on).foregroundStyle(.tint.secondary)
            Button("Button") {}.foregroundStyle(.pink.gradient)
            VStack {
                Text("Styled").padding(4).background(.background)
            }
            .backgroundStyle(.tint.secondary)
        }
        .padding()
        .background(.background)
    }
}
