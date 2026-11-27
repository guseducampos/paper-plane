import SwiftUI

struct ContentView: View {
    @State private var amount = 1.5
    let digits = 2
    var body: some View {
        TextField("Amount", value: $amount, format: .number.precision(.fractionLength(digits)))
    }
}
