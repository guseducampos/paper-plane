import SwiftUI

struct Card<Content: View>: View {
    let content: Content

    var body: some View { content.padding() }
}

func label(_ card: Card) -> String {
    "card"
}

struct ContentView: View {
    var body: some View { Card(content: Text("a")) }
}
