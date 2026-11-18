import SwiftUI

struct Boxed<Content: View>: View {
    var content: Content

    init(_ content: Content) {
        self.content = content
    }

    var body: some View {
        content
    }
}

struct Padded<Content: View>: View {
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

struct Pressable<Label: View>: View {
    @ViewBuilder let label: () -> Label

    var body: some View {
        Button(action: {}) { label() }
    }
}

struct ContentView: View {
    var body: some View {
        VStack(spacing: 8) {
            Boxed(Text("Boxed"))
            Padded { Text("Padded") }
            Padded { }
            Pressable { Text("Press") }
        }
        .frame(width: 200)
    }
}
