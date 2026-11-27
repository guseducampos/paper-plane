import SwiftUI
struct ContentView: View {
    let flag = true
    let off = false
    let x = 1234.5
    var body: some View {
        VStack {
            Text(flag ? "A \(x, format: .number)" : "B")
            Text(off ? "A" : "B \(x, format: .currency(code: "USD"))")
            Button(flag ? "Buy \(x, format: .number)" : "Sold") {}
            Label(flag ? "L \(x, format: .number)" : "M", systemImage: "star")
        }
        .padding()
    }
}
