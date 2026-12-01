import SwiftUI

struct Detail: View {
    @State private var loaded = false

    var body: some View {
        Text(loaded ? "Loaded" : "Loading")
            .onAppear { loaded = true }
    }
}

struct ContentView: View {
    @State private var showing = false

    var body: some View {
        NavigationStack {
            Button("Show") { showing = true }
                .navigationDestination(isPresented: $showing) { Detail() }
        }
        .frame(width: 320, height: 200)
    }
}
