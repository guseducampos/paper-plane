import SwiftUI
struct Ladder<Content: View>: View {
    let depth: Int
    @ViewBuilder let content: () -> Content
    var body: some View {
        HStack {
            content()
            if depth > 0 {
                Ladder(depth: depth - 1) { content().padding() }
            }
        }
    }
}
struct ContentView: View {
    var body: some View { Ladder(depth: 1) { Text("step") } }
}
