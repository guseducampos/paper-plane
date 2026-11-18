import SwiftUI

struct Card<Content: View>: View {
    @ViewBuilder let content: () -> Content

    var body: some View {
        content().padding()
    }
}

extension Card where Content == Text {
    init(text: String) {
        self.init { Text(text).bold() }
    }
}

struct ContentView: View {
    var body: some View {
        Card(text: "Hello")
    }
}
