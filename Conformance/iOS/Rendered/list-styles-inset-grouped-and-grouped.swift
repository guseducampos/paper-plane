import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack(spacing: 0) {
            List {
                Section(header: Text("Inset grouped"), footer: Text("Rows sit in a rounded card.")) {
                    Text("Wi-Fi")
                    Text("Bluetooth")
                }
            }
            .listStyle(.insetGrouped)
            List {
                Section("Grouped") {
                    Text("General")
                    Text("Privacy")
                }
            }
            .listStyle(.grouped)
        }
    }
}
