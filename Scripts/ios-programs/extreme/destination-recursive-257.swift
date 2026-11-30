import SwiftUI

struct Level: View {
    let depth: Int
    @State private var showing = true

    var body: some View {
        Text("Level \(depth)")
            .navigationDestination(isPresented: $showing) {
                if depth > 1 {
                    Level(depth: depth - 1)
                } else {
                    Text("Deepest")
                }
            }
    }
}

struct ContentView: View {
    var body: some View {
        NavigationStack {
            Level(depth: 257)
        }
    }
}
