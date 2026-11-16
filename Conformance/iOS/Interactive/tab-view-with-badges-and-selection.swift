import SwiftUI

struct ContentView: View {
    @State private var tab = 0
    @State private var inbox = 3

    var body: some View {
        TabView(selection: $tab) {
            Tab("Inbox", systemImage: "tray", value: 0) {
                VStack(spacing: 12) {
                    Text("Inbox \(inbox)")
                    Button("Read one") { inbox -= 1 }
                }
            }
            .badge(inbox)
            Tab("Sent", systemImage: "paperplane", value: 1) {
                Text("Sent items")
            }
        }
        .onChange(of: tab) { _, newValue in print("tab", newValue) }
    }
}
