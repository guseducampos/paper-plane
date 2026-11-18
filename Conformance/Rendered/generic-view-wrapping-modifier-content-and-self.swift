import SwiftUI

struct Frame<Content: View>: View {
    @ViewBuilder let content: () -> Content

    var body: some View {
        content()
            .padding(8)
            .border(Color.purple)
    }
}

struct Framed: ViewModifier {
    func body(content: Content) -> some View {
        Frame { content }
    }
}

extension View {
    func doubleFramed() -> some View {
        Frame { self.modifier(Framed()) }
    }
}

struct ContentView: View {
    var body: some View {
        VStack {
            Text("Modifier").modifier(Framed())
            Text("Extension").doubleFramed()
        }
        .frame(width: 200)
    }
}
