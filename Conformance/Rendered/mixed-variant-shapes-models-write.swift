import SwiftUI

struct Boxed<Extra, Content: View>: View {
    let extra: Extra
    var content: Content

    init(extra: Extra, _ content: Content) {
        self.extra = extra
        self.content = content
    }

    var body: some View {
        content
    }
}

struct Padded<Extra, Content: View>: View {
    let extra: Extra
    @ViewBuilder let content: () -> Content

    var wrapped: some View {
        content().padding(4)
    }

    var body: some View {
        wrapped
            .overlay(decorate(content()))
            .background { content().opacity(0.2) }
    }

    func decorate(_ view: some View) -> some View {
        view.border(Color.orange)
    }
}

struct Pressable<Extra, Label: View>: View {
    let extra: Extra
    @ViewBuilder let label: () -> Label

    var body: some View {
        Button(action: {}) { label() }
    }
}

struct ContentView: View {
    var body: some View {
        VStack(spacing: 8) {
            Boxed(extra: 0, Text("Boxed"))
            Padded(extra: 0) { Text("Padded") }
            Padded(extra: 0) { }
            Pressable(extra: 0) { Text("Press") }
        }
        .frame(width: 200)
    }
}
