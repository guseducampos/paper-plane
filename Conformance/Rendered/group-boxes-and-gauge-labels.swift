import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack(spacing: 12) {
            GroupBox("Title") {
                Text("Titled box")
            }
            GroupBox {
                Text("Labeled box")
            } label: {
                Label("Info", systemImage: "info.circle")
            }
            Gauge(value: 0.5) {
                Text("Level")
            } currentValueLabel: {
                Text("50")
            } markedValueLabels: {
                Text("low")
                Text("high")
            }
        }
        .padding()
        .frame(width: 300)
    }
}
