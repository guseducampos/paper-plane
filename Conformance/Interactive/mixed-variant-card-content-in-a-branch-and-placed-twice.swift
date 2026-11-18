import SwiftUI

struct Expander<Item, Content: View>: View {
    let items: [Item]
    @ViewBuilder let content: () -> Content
    @State private var isOpen = true

    var body: some View {
        VStack {
            Button(isOpen ? "Close \(items.count)" : "Open \(items.count)") { isOpen.toggle() }
            if isOpen {
                content()
            }
        }
    }
}

struct Twice<Item, Content: View>: View {
    let items: [Item]
    let content: Content

    init(items: [Item], @ViewBuilder content: () -> Content) {
        self.items = items
        self.content = content()
    }

    var body: some View {
        HStack {
            Text("\(items.count)")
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
            Expander(items: [1, 2]) {
                Counter()
            }
            Twice(items: ["a"]) {
                Counter()
            }
        }
        .frame(width: 260, height: 160)
    }
}
