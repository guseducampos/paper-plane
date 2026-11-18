import SwiftUI
struct Fruit: Identifiable { let id: Int; let name: String }
struct CardList<Item: Identifiable, Row: View>: View {
    let items: [Item]
    @ViewBuilder let row: (Item) -> Row
    var body: some View { VStack { ForEach(items) { item in row(item) } } }
}
struct ContentView: View {
    var body: some View { CardList(items: [1, 2]) { Text("\($0)") } }
}
