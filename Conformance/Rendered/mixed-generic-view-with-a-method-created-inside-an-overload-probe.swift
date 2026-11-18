import SwiftUI

struct Fruit: Identifiable {
    let id: Int
    let name: String
}

struct CardList<Item: Identifiable, Row: View>: View {
    let items: [Item]
    @ViewBuilder let row: (Item) -> Row

    func tapped(_ item: Item) {
        print("tap \(item.id)")
    }

    var body: some View {
        VStack {
            ForEach(items) { item in
                Button { tapped(item) } label: { row(item) }
            }
        }
    }
}

struct ContentView: View {
    let fruits = [Fruit(id: 1, name: "Fig")]

    func describe(_ value: Int) -> String { "number \(value)" }
    func describe(_ value: some View) -> String { "a view" }

    var body: some View {
        VStack {
            Text(describe(CardList(items: fruits) { Text($0.name) }))
            CardList(items: fruits) { fruit in Text(fruit.name) }
        }
        .frame(width: 200)
    }
}
