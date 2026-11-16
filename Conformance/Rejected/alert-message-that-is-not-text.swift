import SwiftUI

struct ContentView: View {
    @State private var showing = true
    var body: some View {
        Text("a")
            .alert("Note", isPresented: $showing) {
                Button("OK") { }
            } message: {
                Label("Details", systemImage: "info.circle")
            }
    }
}
