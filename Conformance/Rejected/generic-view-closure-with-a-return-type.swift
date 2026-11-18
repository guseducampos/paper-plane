import SwiftUI

struct Card<Content: View>: View {
    @ViewBuilder let content: () -> Content

    var body: some View { content() }
}

struct ContentView: View {
    var body: some View {
        Card { () -> Text in
            Text("a")
        }
    }
}
