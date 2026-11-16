import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack(spacing: 0) {
            List {
                Text("Plain one")
                Text("Plain two")
            }
            .listStyle(.plain)
            List {
                Section("Library") {
                    Label("Books", systemImage: "book")
                    Label("Music", systemImage: "music.note")
                }
            }
            .listStyle(.sidebar)
        }
    }
}
