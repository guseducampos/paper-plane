import SwiftUI

struct Listing<Item: Identifiable, Row: View>: View {
    let items: [Item]
    @ViewBuilder let row: (Item) -> Row

    var body: some View {
        VStack {
            ForEach(items) { item in row(item) }
        }
    }
}

struct Fruit: Identifiable {
    let id: Int
    let name: String
}

struct ContentView: View {
    var body: some View {
        Listing(items: [Fruit(id: 1, name: "Apple")]) { fruit in
            Text(fruit.name)
        }
    }
}
