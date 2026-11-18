import SwiftUI
struct Fruit: Identifiable { let id: Int; let name: String }
struct CardList<Item: Identifiable, Row: View>: View {
    let items: [Item]
    @ViewBuilder let row: (Item) -> Row
    var body: some View {
        VStack {
            ForEach(items) { item in
                Text(item.name)
                row(item)
            }
        }
    }
}
struct ContentView: View {
    var body: some View { CardList(items: [Fruit(id: 1, name: "a")]) { Text($0.name) } }
}
