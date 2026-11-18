import Charts
import SwiftUI

struct Sale: Identifiable {
    let id: Int
    let amount: Double
}

struct ContentView: View {
    @State private var choice = 0
    @State private var number = 4
    @State private var showsAlert = true
    let sales = [Sale(id: 0, amount: 3), Sale(id: 1, amount: 5)]
    var body: some View {
        TabView {
            Tab("greeting", systemImage: "star") {
                Form {
                    Section("greeting") {
                        LabeledContent("greeting", value: "value")
                        DisclosureGroup("greeting") { Text("inside") }
                        ProgressView("greeting", value: 0.5)
                        Menu("greeting") { Button("greeting") {} }
                        Picker("greeting", selection: $choice) {
                            Text("greeting").tag(0)
                            Text("other").tag(1)
                        }
                        TextField("greeting", value: $number, format: .number)
                        GroupBox("greeting") { Text("boxed") }
                        Text("row").badge("greeting")
                    }
                    Chart(sales) { sale in
                        BarMark(x: .value("greeting", sale.id), y: .value("greeting", sale.amount))
                    }
                    .chartXAxisLabel("greeting")
                    .chartYAxisLabel("greeting")
                    .frame(height: 120)
                }
                .alert("greeting", isPresented: $showsAlert) {}
            }
            Tab("greeting", systemImage: "circle") {
                Text("second")
            }
        }
        .frame(width: 420, height: 560)
    }
}
