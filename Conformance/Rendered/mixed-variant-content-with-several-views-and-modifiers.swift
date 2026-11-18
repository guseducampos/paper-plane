import SwiftUI

struct Tiles<Extra, Content: View>: View {
    let extra: Extra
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
            Nested(extra: 0) {
                content()
            }
        }
    }
}

struct Nested<Extra, Inner: View>: View {
    let extra: Extra
    let inner: Inner

    init(extra: Extra, @ViewBuilder inner: () -> Inner) {
        self.extra = extra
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
        Tiles(extra: 0) {
            Text("A")
            Text("B")
            if showsThird {
                Text("C")
            }
        }
        .frame(width: 260)
    }
}
