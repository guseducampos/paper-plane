import SwiftUI

struct Wrap<Item, Row: View>: View {
    let item: Item
    @ViewBuilder let row: (Item) -> Row
    var body: some View { row(item) }
}

struct Card<Content: View>: View {
    let content: Content
    var body: some View {
        Wrap(item: [content]) { items in Text("\(items.count)") }
    }
}

struct ContentView: View {
    var body: some View { Card(content: Text("a")) }
}
