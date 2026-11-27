import SwiftUI

struct ContentView: View {
    let wide = Int.min...Int.max
    let past = 1000...Int.max
    let limit = 10_000
    let values = [Double.infinity, -Double.infinity, Double.nan, 1e308, -5e-324]

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("A \(1.5, format: .number.precision(.fractionLength(wide)))")
            Text("B \(1234, format: .number.precision(.significantDigits(past)))")
            Text("C \(2.5, format: .number.precision(.fractionLength(limit)))")
            Text("D \(7, format: .percent.precision(.significantDigits(limit)))")
            Text("E \(Int.min, format: .currency(code: "USD").sign(strategy: .always()))")
            Text("F \(Int.max, format: .number.notation(.compactName))")
            ForEach(values.indices, id: \.self) { index in
                Text("G \(values[index], format: .number.notation(.scientific)) \(values[index], format: .currency(code: "EUR"))")
            }
        }
        .padding()
        .frame(width: 520)
    }
}
