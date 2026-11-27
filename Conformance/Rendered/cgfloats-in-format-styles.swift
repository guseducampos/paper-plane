import SwiftUI

struct ContentView: View {
    let width: CGFloat = 1234.5678
    let ratio: CGFloat = 0.256

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            GeometryReader { geo in
                Text("Width \(geo.size.width, format: .number) by \(geo.size.height, format: .number.precision(.fractionLength(1)))")
            }
            .frame(width: 300, height: 30)
            Text(width, format: .number)
            Text(ratio, format: .percent)
            Text("Stored \(width, format: .number.precision(.significantDigits(3))) at \(ratio, format: .percent)")
            Text(width, format: .currency(code: "USD"))
        }
        .padding()
        .frame(width: 420)
    }
}
