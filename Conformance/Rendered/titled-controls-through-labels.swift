import SwiftUI

struct ContentView: View {
    @State private var isOn = false
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ControlGroup("Group") {
                Button("One") {}
                Button("Two") {}
            }
            ControlGroup("Tools", systemImage: "hammer") {
                Button("Cut") {}
            }
            Button("Share **now**", systemImage: "square.and.arrow.up") {}
            Button("Delete", systemImage: "trash", role: .destructive) {}
            Toggle("Wi-Fi", systemImage: "wifi", isOn: $isOn)
            Menu("Sort", systemImage: "arrow.up.arrow.down") {
                Button("Name") {}
            }
            List {
                Text("Inbox").badge("3 new")
                Text("Sent").badge(2)
            }
            .frame(height: 90)
            Text("Hover").help("A tip")
        }
        .padding()
        .frame(width: 320)
    }
}
