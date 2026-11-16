import SwiftUI

struct Detail: View {
    @Environment(\.dismiss) private var dismiss
    @State private var saved = 0

    var body: some View {
        VStack(spacing: 6) {
            Text("Saved \(saved)")
            Button("Save") {
                saved += 1
                print("saved \(saved)")
            }
            Button("Close") { dismiss() }
        }
        .padding()
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Text("Saved \(saved)")
            }
        }
    }
}

struct ContentView: View {
    @State private var count = 0

    var body: some View {
        NavigationStack {
            VStack(spacing: 6) {
                Text("Count \(count)")
                Button("Increment") { count += 1 }
                NavigationLink("Details") { Detail() }
            }
            .padding()
            .navigationTitle("Toolbar")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Label("Count \(count)", systemImage: "number")
                }
            }
        }
    }
}
