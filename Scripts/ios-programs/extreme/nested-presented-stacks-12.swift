import SwiftUI

struct Level: View {
    let depth: Int

    var body: some View {
        NavigationStack {
            Text("Level \(depth)")
                .navigationDestination(isPresented: .constant(true)) {
                    if depth > 1 {
                        Level(depth: depth - 1)
                    } else {
                        Text("Deepest")
                    }
                }
        }
    }
}

struct ContentView: View {
    var body: some View {
        Level(depth: 12)
    }
}
