import SwiftUI

struct Expander<Content: View>: View {
    @ViewBuilder let content: () -> Content
    @State private var isOpen = true

    var body: some View {
        VStack {
            Button(isOpen ? "Close" : "Open") { isOpen.toggle() }
            if isOpen {
                content()
            }
        }
    }
}

struct Twice<Content: View>: View {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        HStack {
            content
            content
        }
    }
}

struct Counter: View {
    @State private var count = 0

    var body: some View {
        Button("Count \(count)") { count += 1 }
    }
}

struct ContentView: View {
    var body: some View {
        VStack(spacing: 12) {
            Expander {
                Counter()
            }
            Twice {
                Counter()
            }
        }
        .frame(width: 260, height: 160)
    }
}
