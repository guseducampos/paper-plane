import SwiftUI

struct Panel<Extra, Content: View>: View {
    let extra: Extra
    let content: Content

    init(extra: Extra, @ViewBuilder content: () -> Content) {
        self.extra = extra
        self.content = content()
    }

    var body: some View {
        content.padding()
    }
}

struct ContentView: View {
    var body: some View {
        Panel(extra: 0) { Text("Hello") }
    }
}
