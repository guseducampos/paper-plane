import SwiftUI

struct Card<Content: View>: View {
    @ViewBuilder let content: () -> Content

    var body: some View {
        content()
    }
}

extension Card where Content == EmptyView {
    func describe() -> String { "empty" }
}

struct ContentView: View {
    var body: some View {
        Card { EmptyView() }
    }
}
