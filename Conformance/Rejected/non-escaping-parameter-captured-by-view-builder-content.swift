import SwiftUI

struct Card<Content: View>: View {
    @ViewBuilder let content: () -> Content
    var body: some View { content() }
}

struct ContentView: View {
    func labeled(_ text: () -> String) -> some View {
        Card { Text(text()) }
    }

    var body: some View {
        labeled { "hi" }
    }
}
