import SwiftUI

struct Card<Content: View>: View {
    let content: () -> Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content
    }

    var body: some View { content() }
}

struct ContentView: View {
    var body: some View { Card { Text("a") } }
}
