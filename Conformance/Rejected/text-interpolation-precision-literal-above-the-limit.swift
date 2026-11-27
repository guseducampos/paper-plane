import SwiftUI

struct ContentView: View {
    var body: some View {
        Text("Total \(1.5, format: .number.precision(.fractionLength(10_001)))")
    }
}
