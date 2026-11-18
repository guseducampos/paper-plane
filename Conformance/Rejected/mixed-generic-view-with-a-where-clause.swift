import SwiftUI
struct CardList<Item, Row: View>: View where Item: Identifiable {
    let items: [Item]
    @ViewBuilder let row: (Item) -> Row
    var body: some View { VStack { ForEach(items) { item in row(item) } } }
}
struct Fruit: Identifiable { let id: Int }
struct ContentView: View {
    var body: some View { CardList(items: [Fruit(id: 1)]) { Text("\($0.id)") } }
}
