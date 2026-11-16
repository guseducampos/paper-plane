import SwiftUI

struct ContentView: View {
    @State private var amount = 20.0
    @State private var count = 3
    @State private var tip = 0.15

    var body: some View {
        VStack(spacing: 8) {
            Text("Amount \(amount), count \(count), tip \(tip)")
            TextField("Amount", value: $amount, format: .number)
            TextField("Count", value: $count, format: .number)
            TextField("Tip", value: $tip, format: .percent)
            Button("Show") {
                print("amount \(amount) count \(count) tip \(tip)")
            }
        }
        .padding()
        .frame(width: 280)
    }
}
