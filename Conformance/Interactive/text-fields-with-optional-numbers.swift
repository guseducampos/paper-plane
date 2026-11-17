import SwiftUI

struct ContentView: View {
    @State private var amount: Double?
    @State private var count: Int? = 3
    @State private var price: Double? = 4.5

    var body: some View {
        VStack(spacing: 8) {
            Text("Amount \(amount ?? -1), count \(count ?? -1), price \(price ?? -1)")
            TextField("Amount", value: $amount, format: .number)
            TextField("Count", value: $count, format: .number)
            TextField("Price", value: $price, format: .currency(code: "USD"))
            Button("Show") {
                print("amount \(amount ?? -1) count \(count ?? -1) price \(price ?? -1) nil \(amount == nil) \(count == nil)")
            }
            Button("Clear") {
                amount = nil
                count = nil
            }
        }
        .padding()
        .frame(width: 300)
    }
}
