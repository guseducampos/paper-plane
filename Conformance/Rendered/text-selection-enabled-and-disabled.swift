import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Selectable body text")
                .textSelection(.enabled)
            Text("Plain text")
                .textSelection(.disabled)
            VStack {
                Text("Inside a stack")
                Label("Label", systemImage: "doc")
            }
            .textSelection(.enabled)
        }
        .padding()
    }
}
