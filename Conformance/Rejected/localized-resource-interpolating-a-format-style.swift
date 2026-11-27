import SwiftUI

struct ContentView: View {
    let stored: LocalizedStringResource = "Pay \(1.5, format: .currency(code: "USD"))"
    var body: some View {
        Text(stored).padding()
    }
}
