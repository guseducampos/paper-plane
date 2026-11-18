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

struct Collapsible: ViewModifier {
    func body(content: Content) -> some View {
        Expander { content }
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
        Counter()
            .modifier(Collapsible())
            .frame(width: 200, height: 120)
    }
}
