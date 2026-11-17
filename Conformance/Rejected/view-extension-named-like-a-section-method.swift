import SwiftUI

extension View {
    func collapsible(_ isOn: Bool) -> some View {
        opacity(isOn ? 1 : 0.5)
    }
}

struct ContentView: View {
    var body: some View {
        List {
            Section("Fruits") {
                Text("Apple")
            }
            .collapsible(false)
        }
    }
}
