import SwiftUI

struct ContentView: View {
    let price = 1234.5
    let tip = 0.18
    let count = 42
    let ratio = 0.333

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(price, format: .currency(code: "USD"))
            Text(price, format: .number.precision(.fractionLength(1)))
            Text(ratio, format: .percent)
            Text(count, format: .number)
            Text(count, format: .currency(code: "EUR"))
            Text(ratio, format: .number.precision(.fractionLength(0...2)))
            Text(price.formatted(.number.precision(.fractionLength(0...4))))
            Text("Total: \(price.formatted(.currency(code: "USD")))")
            Text(String(format: "%.2f", price))
            Text(String("Formatted".prefix(4)))
            Text(String("Formatted".dropFirst(5)))
            Form {
                LabeledContent("Tip", value: tip, format: .percent)
                LabeledContent("Total", value: price, format: .currency(code: "USD"))
                LabeledContent("Count", value: count, format: .number)
            }
            .frame(height: 140)
        }
        .padding()
        .frame(width: 320)
    }
}
