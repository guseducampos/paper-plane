import SwiftUI

struct ContentView: View {
    @State private var largest = 1_000_000_000
    @State private var smallest = -1_000_000_000.0
    @State private var tiny = 0.000_000_1
    @State private var share = 1_000_000_000.0

    var body: some View {
        VStack {
            TextField("Largest", value: $largest, format: .currency(code: "JPY").precision(.fractionLength(15)))
            TextField("Smallest", value: $smallest, format: .number.precision(.fractionLength(0...15)))
            TextField("Tiny", value: $tiny, format: .percent.precision(.fractionLength(15)))
            TextField("Share", value: $share, format: .percent)
        }
        .frame(width: 420)
        .padding()
    }
}
