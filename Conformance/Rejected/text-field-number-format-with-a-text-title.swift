import SwiftUI

struct ContentView: View {
    @State private var amount = 0.0

    var body: some View {
        TextField(Text("Amount"), value: $amount, format: .number)
    }
}
