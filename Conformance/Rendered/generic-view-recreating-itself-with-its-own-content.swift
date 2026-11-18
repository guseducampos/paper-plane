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
struct ContentView: View {
    var body: some View { Nest(depth: 2) { Text("level") } }
}
