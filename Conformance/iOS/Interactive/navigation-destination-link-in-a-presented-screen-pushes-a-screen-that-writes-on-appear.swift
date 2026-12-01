import SwiftUI

struct Leaf: View {
    @State private var loaded = false

    var body: some View {
        Text(loaded ? "Leaf loaded" : "Leaf loading")
            .onAppear { loaded = true }
    }
}

struct Middle: View {
    var body: some View {
        NavigationLink("Push leaf") { Leaf() }
    }
}

struct ContentView: View {
    @State private var showing = false

    var body: some View {
        NavigationStack {
            Button("Show") { showing = true }
                .navigationDestination(isPresented: $showing) { Middle() }
        }
        .frame(width: 320, height: 200)
    }
}
