import SwiftUI

struct ContentView: View {
    let balance = 2_480.75

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading) {
                Text("Balance \(balance, format: .currency(code: "USD"))")
                Text("Change \(0.034, format: .percent.sign(strategy: .always()))")
            }
            .padding(24)
            .navigationTitle("Wallet \(balance, format: .number.precision(.fractionLength(0)))")
        }
    }
}
