import SwiftUI

struct ContentView: View {
    @State private var volume = 0.3
    @State private var brightness = 40.0
    @State private var count = 4
    @State private var weight = 2.5
    let lowest = 0
    let highest = 10

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Slider(value: $volume)
            Slider(value: $brightness, in: 0...100) {
                Text("Brightness")
            }
            Slider(value: $volume, in: 0.0...1.0) {
                Text("Volume")
            } minimumValueLabel: {
                Image(systemName: "speaker")
            } maximumValueLabel: {
                Image(systemName: "speaker.wave.3")
            }
            Stepper("Count: \(count)", value: $count, in: lowest...highest)
            Stepper(value: $weight, step: 0.5) {
                Text("Weight \(weight, specifier: "%.1f")")
            }
            Stepper("Unbounded \(count)", value: $count)
            Gauge(value: brightness, in: 0...100) {
                Text("Level")
            }
            Text("A long line of text that may wrap onto more lines")
                .lineLimit(1...2)
        }
        .padding()
        .frame(width: 320)
    }
}
