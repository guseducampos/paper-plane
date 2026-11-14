import SwiftUI

struct ContentView: View {
    @State private var bill = 42.5
    @State private var tipPercent = 15
    @State private var people = 2

    var tip: Double { bill * Double(tipPercent) / 100 }
    var total: Double { bill + tip }
    var share: Double { total / Double(people) }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Tip Calculator")
                .font(.title2.bold())
            Stepper("Tip: \(tipPercent)%", value: $tipPercent, in: 0...30, step: 5)
            Stepper("People: \(people)", value: $people, in: 1...10)
            Divider()
            LabeledContent("Bill", value: String(bill))
            Text("Tip: \(tip, specifier: "%.2f")")
            Text("Total: \(total, specifier: "%.2f")")
                .fontWeight(.semibold)
            Text("Each: \(share, specifier: "%.2f")")
                .foregroundStyle(.blue)
        }
        .padding()
        .frame(width: 280)
    }
}
