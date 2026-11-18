import SwiftUI

struct Tiles<Content: View>: View {
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(spacing: 4) {
            HStack {
                content()
                    .padding(6)
                    .background(Color.green.opacity(0.3))
            }
            Text("Overlay")
                .frame(width: 120, height: 40)
                .overlay(alignment: .topTrailing) { content().font(.caption2) }
            Nested {
                content()
            }
        }
    }
}

struct Nested<Inner: View>: View {
    let inner: Inner

    init(@ViewBuilder inner: () -> Inner) {
        self.inner = inner()
    }

    var body: some View {
        VStack {
            inner
        }
        .border(Color.red)
    }
}

struct ContentView: View {
    @State private var showsThird = true

    var body: some View {
        Tiles {
            Text("A")
            Text("B")
            if showsThird {
                Text("C")
            }
        }
        .frame(width: 260)
    }
}
