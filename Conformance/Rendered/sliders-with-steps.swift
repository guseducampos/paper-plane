import SwiftUI

struct ContentView: View {
    @State private var minutes = 10.0
    @State private var level = 0.25
    @State private var lower = 0.0
    @State private var upper = 1.0
    @State private var step = 0.25
    let range = 5.0

    var body: some View {
        VStack {
            Slider(value: $minutes, in: 5...30, step: 1) {
                Text("Length")
            }
            Slider(value: $level, in: lower...upper, step: step)
            Slider(value: $minutes, in: range...30, step: 5) {
                Text("Coarse")
            } minimumValueLabel: {
                Text("5")
            } maximumValueLabel: {
                Text("30")
            }
            Text("\(Int(minutes)) minutes, level \(level)")
        }
        .padding()
        .frame(width: 320)
    }
}
