import SwiftUI

struct ContentView: View {
    @State private var amount = 0.0

    var body: some View {
        TextField("Amount", value: $amount, format: .number, prompt: Text("0"))
    }
}
