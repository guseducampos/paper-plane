import SwiftUI

struct ContentView: View {
    @State private var bill = 50.0
    @State private var tipPercent = 18
    @State private var people = 2

    let tips = [10, 15, 18, 20, 25]

    var tip: Double { bill * Double(tipPercent) / 100 }
    var total: Double { bill + tip }
    var perPerson: Double { total / Double(people) }

    var body: some View {
        NavigationStack {
            Form {
                Section("Bill") {
                    TextField("Amount", value: $bill, format: .currency(code: "USD"))
                        .keyboardType(.decimalPad)
                    Stepper("People: \(people)", value: $people, in: 1...20)
                }
                Section("Tip") {
                    Picker("Tip", selection: $tipPercent) {
                        ForEach(tips, id: \.self) {
                            Text("\($0)%")
                        }
                    }
                    .pickerStyle(.segmented)
                }
                Section("Result") {
                    LabeledContent("Tip", value: tip, format: .currency(code: "USD"))
                    LabeledContent("Total", value: total, format: .currency(code: "USD"))
                    LabeledContent("Per person") {
                        Text(perPerson, format: .currency(code: "USD"))
                            .bold()
                    }
                }
            }
            .navigationTitle("Tip Calculator")
        }
    }
}
