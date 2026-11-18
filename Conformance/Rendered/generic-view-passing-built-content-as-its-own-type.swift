import SwiftUI

struct Card<Content: View>: View {
    @ViewBuilder let content: () -> Content

    func framed(_ inner: Content) -> some View {
        inner.padding(6).border(Color.teal)
    }

    var body: some View {
        framed(content())
    }
}

struct Holder<Content: View>: View {
    let content: Content

    init(content: Content) {
        self.content = content
    }

    init(@ViewBuilder build: () -> Content) {
        self.init(content: build())
    }

    var body: some View {
        content.padding(4).background(Color.yellow.opacity(0.3))
    }
}

struct ContentView: View {
    var body: some View {
        VStack(spacing: 8) {
            Card { Text("Framed") }
            Holder { Text("Delegated") }
            Holder(content: Text("Direct"))
        }
        .frame(width: 200)
    }
}
