import SwiftUI

struct Card<Extra, Content: View>: View {
    let extra: Extra
    @ViewBuilder let content: () -> Content

    func framed(_ inner: Content) -> some View {
        inner.padding(6).border(Color.teal)
    }

    var body: some View {
        framed(content())
    }
}

struct Holder<Extra, Content: View>: View {
    let extra: Extra
    let content: Content

    init(extra: Extra, content: Content) {
        self.extra = extra
        self.content = content
    }

    init(extra: Extra, @ViewBuilder build: () -> Content) {
        self.init(extra: extra, content: build())
    }

    var body: some View {
        content.padding(4).background(Color.yellow.opacity(0.3))
    }
}

struct ContentView: View {
    var body: some View {
        VStack(spacing: 8) {
            Card(extra: 0) { Text("Framed") }
            Holder(extra: 0) { Text("Delegated") }
            Holder(extra: 0, content: Text("Direct"))
        }
        .frame(width: 200)
    }
}
