import SwiftUI

struct ContentView: View {
    @State private var bill = 42.5
    @State private var people = 3
    @State private var rate = 0.175
    @State private var cents = 1234
    let label = "Weight"

    var body: some View {
        Form {
            TextField("Bill", value: $bill, format: .currency(code: "USD"))
            TextField("People", value: $people, format: .number)
            TextField("Rate", value: $rate, format: .percent.precision(.fractionLength(1)))
            TextField("Cents", value: $cents, format: .currency(code: "EUR"))
            TextField(label, value: $bill, format: .number.precision(.fractionLength(0...2)))
            TextField("Share", value: $people, format: .percent)
        }
        .frame(width: 300)
        .padding()
    }
}
