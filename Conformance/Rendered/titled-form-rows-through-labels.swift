import Charts
import SwiftUI

struct Sale: Identifiable {
    let id: Int
    let amount: Double
}

struct ContentView: View {
    @State private var choice = 0
    @State private var number = 4
    let sales = [Sale(id: 0, amount: 3), Sale(id: 1, amount: 5)]
    var body: some View {
        Form {
            Section("Details") {
                LabeledContent("Name", value: "value")
                DisclosureGroup("More") { Text("inside") }
                ProgressView("Loading", value: 0.5)
                Menu("Actions") { Button("Run") {} }
                Picker("Choice", selection: $choice) {
                    Text("First").tag(0)
                    Text("Second").tag(1)
                }
                TextField("Count", value: $number, format: .number)
                GroupBox("Box") { Text("boxed") }
                Text("row").badge("new")
            }
            Chart(sales) { sale in
                BarMark(x: .value("Day", sale.id), y: .value("Amount", sale.amount))
            }
            .chartXAxisLabel("Day")
            .chartYAxisLabel("Amount")
            .frame(height: 120)
        }
        .frame(width: 420, height: 520)
    }
}
