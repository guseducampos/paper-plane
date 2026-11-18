import SwiftUI

struct Card<Content: View>: View {
    let content: () -> Content

    init(@MainActor content: @escaping () -> Content) {
        self.content = content
    }

    var body: some View { content() }
}

struct ContentView: View {
    var body: some View { Card { Text("a") } }
}
