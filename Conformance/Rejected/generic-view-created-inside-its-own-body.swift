import SwiftUI
struct Card<Content: View>: View {
    let depth: Int
    @ViewBuilder let content: () -> Content
    var body: some View {
        VStack {
            content()
            if depth > 0 {
                Card(depth: depth - 1) { Text("inner") }
            }
        }
    }
}
struct ContentView: View {
    var body: some View { Card(depth: 1) { Text("outer") } }
}
