import SwiftUI

struct ContentView: View {
    let done = 3.0
    let total = 8.0

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            ProgressView(value: 0.25)
            ProgressView(value: done, total: total)
            ProgressView("Uploading", value: 0.6)
            ProgressView(value: 0.8) {
                Text("Downloading")
            } currentValueLabel: {
                Text("80%")
            }
            ProgressView(value: 1.5)
            ProgressView(value: -1)
            Gauge(value: 0.4) {
                Text("Battery")
            }
            Gauge(value: done / total) {
                Text("Steps")
            } currentValueLabel: {
                Text("\(Int(done))")
            }
        }
        .padding()
        .frame(width: 320)
    }
}
