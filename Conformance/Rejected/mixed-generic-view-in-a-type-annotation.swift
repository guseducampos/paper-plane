import SwiftUI
struct Fruit: Identifiable { let id: Int; let name: String }
struct CardList<Item: Identifiable, Row: View>: View {
    let items: [Item]
    @ViewBuilder let row: (Item) -> Row
    var body: some View { VStack { ForEach(items) { item in row(item) } } }
}
struct ContentView: View {
    let list: CardList<Fruit, Text> = CardList(items: []) { Text($0.name) }
    var body: some View { list }
}
