import SwiftUI
import Charts

struct ContentView: View {
    @State private var on = true

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Hue").padding(4).background(Color.red).hueRotation(.degrees(90))
            Toggle("Toggle font", isOn: $on).font(.system(size: 11, weight: .light))
            Button("Button font") { }.font(.callout.italic())
            Text("Two levels").foregroundStyle(Color.red.opacity(0.8), Color.blue.opacity(0.5))
            Text("Bordered").padding(3).border(Color.green.opacity(0.6), width: 3)
            Text("Overlay").padding(6).background(Color.yellow).overlay(Color.black.opacity(0.2))
            Text("Shadow").shadow(color: Color.black.opacity(0.4), radius: 2, x: 1, y: 1)
            Text("Multiply").padding(4).background(Color.white).colorMultiply(Color(red: 0.9, green: 0.6, blue: 0.3))
            Text("Underlined").underline(color: Color.purple.opacity(0.7))
            Text("Struck").strikethrough(true, color: Color(white: 0.4))
            Text("Wrapped color").foregroundStyle(Color(Color.red.opacity(0.5)))
            VStack {
                Text("Style").padding(4).background(.background)
            }
            .backgroundStyle(Color.mint.opacity(0.5))
            Chart {
                BarMark(x: .value("Kind", "a"), y: .value("Value", 3)).foregroundStyle(Color.orange.opacity(0.6))
                BarMark(x: .value("Kind", "b"), y: .value("Value", 4)).foregroundStyle(Color(hue: 0.6, saturation: 0.7, brightness: 0.9))
            }
            .frame(height: 60)
        }
        .padding()
    }
}
