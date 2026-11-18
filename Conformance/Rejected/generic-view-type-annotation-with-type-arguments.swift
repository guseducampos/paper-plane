import SwiftUI

struct Card<Content: View>: View {
    let content: Content

    var body: some View { content.padding() }
}

struct ContentView: View {
    var card: Card<Text> { Card(content: Text("a")) }

    var body: some View { card }
}
