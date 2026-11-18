import SwiftUI

struct Card<Content: View>: View {
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack {
            Text(String(describing: Content.self))
            content()
        }
    }
}

struct ContentView: View {
    var body: some View {
        Card { Text("Hello") }
    }
}
