import SwiftUI

struct ContentView: View {
    @State private var count = 0
    @State private var isOn = true

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Button("Add", systemImage: "plus") {
                count += 1
            }
            Button("Delete", systemImage: "trash", role: .destructive) {
                count -= 1
            }
            Button("Plain \(count)", systemImage: "star") {}
                .labelStyle(.iconOnly)
            Button(String("Typed"), systemImage: "bolt") {}
            Toggle("Wi-Fi", systemImage: "wifi", isOn: $isOn)
            Label("Inbox", systemImage: "tray")
            Menu("More", systemImage: "ellipsis.circle") {
                Button("First") {}
            }
            Text("Count \(count)")
        }
        .padding()
    }
}
