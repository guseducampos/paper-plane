import SwiftUI

struct Counter: View {
    @Environment(\.dismiss) private var dismiss
    @State private var taps = 0

    var body: some View {
        VStack(spacing: 12) {
            Text("Taps \(taps)")
            Button("Tap") { taps += 1 }
            Button("Close") { dismiss() }
        }
        .navigationTitle("Counter")
    }
}

struct ContentView: View {
    @State private var opened = 0

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                Text("Opened \(opened)")
                Button("Count") { opened += 1 }
                NavigationLink("Open counter") {
                    Counter()
                }
            }
            .navigationTitle("Home")
        }
    }
}
