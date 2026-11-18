import SwiftUI

struct Card<Content: View>: View {
    let content: Content

    init(title: String) {
        content = Text(title)
    }

    var body: some View { content.padding() }
}

struct ContentView: View {
    var body: some View {
        Card(title: "a")
    }
}
