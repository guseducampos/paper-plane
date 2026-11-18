import SwiftUI
struct Nest<Content: View>: View {
    let depth: Int
    @ViewBuilder let content: () -> Content
    var body: some View {
        VStack(spacing: 2) {
            content()
            if depth > 0 {
                Nest(depth: depth - 1, content: content).padding(.leading, 12)
            }
        }
    }
}
struct Ladder<Content: View>: View {
    let depth: Int
    @ViewBuilder let content: () -> Content
    var body: some View {
        HStack(spacing: 2) {
            content()
            if depth > 0 {
                Ladder(depth: depth - 1) { content() }
            }
        }
    }
}
struct ContentView: View {
    var body: some View {
        VStack {
            Nest(depth: 2) { Text("level") }
            Ladder(depth: 2) { Text("step") }
        }
    }
}
