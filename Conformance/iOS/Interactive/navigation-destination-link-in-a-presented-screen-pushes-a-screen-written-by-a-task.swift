import SwiftUI

struct Leaf: View {
    @State private var phase = "Leaf waiting"

    var body: some View {
        Text(phase)
            .task {
                try? await Task.sleep(for: .milliseconds(20))
                phase = "Leaf done"
            }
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
