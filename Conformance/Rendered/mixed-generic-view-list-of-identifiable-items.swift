import SwiftUI

struct Fruit: Identifiable {
    let id: Int
    let name: String
}

struct CardList<Item: Identifiable, Row: View>: View {
    let items: [Item]
    @ViewBuilder let row: (Item) -> Row

    var body: some View {
        VStack(spacing: 4) {
            ForEach(items) { item in
                row(item)
            }
        }
    }
}

struct ContentView: View {
    let fruits = [Fruit(id: 1, name: "Apple"), Fruit(id: 2, name: "Pear")]
    let numbers = [Fruit(id: 3, name: "Three")]

    var body: some View {
        VStack(spacing: 10) {
            CardList(items: fruits) { fruit in
                Text(fruit.name).padding(4).background(Color.green.opacity(0.2))
            }
            CardList(items: numbers) { fruit in
                HStack {
                    Text("\(fruit.id)")
                    Text(fruit.name).bold()
                }
            }
        }
        .frame(width: 220)
    }
}
