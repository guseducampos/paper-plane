import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ProgressView(value: 0.4).progressViewStyle(.linear)
            ProgressView(value: 0.4).progressViewStyle(.circular)
            ProgressView(value: 0.4).progressViewStyle(.automatic)
            HStack {
                Gauge(value: 0.3) { Text("A") }.gaugeStyle(.accessoryCircular)
                Gauge(value: 0.3) { Text("B") }.gaugeStyle(.accessoryCircularCapacity)
            }
            Gauge(value: 0.6) { Text("C") }.gaugeStyle(.accessoryLinear)
            Gauge(value: 0.6) { Text("D") }.gaugeStyle(.accessoryLinearCapacity)
            Gauge(value: 0.6) { Text("E") }.gaugeStyle(.linearCapacity)
            Gauge(value: 0.6) { Text("F") }.gaugeStyle(.automatic)
            GroupBox { Text("Box") }.groupBoxStyle(.automatic)
            DisclosureGroup("More") { Text("Hidden") }.disclosureGroupStyle(.automatic)
            LabeledContent("Key") { Text("Value") }.labeledContentStyle(.automatic)
        }
        .padding()
        .frame(width: 300)
    }
}
