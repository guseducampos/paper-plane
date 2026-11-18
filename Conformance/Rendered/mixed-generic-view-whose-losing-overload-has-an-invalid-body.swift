import SwiftUI

struct Fruit: Hashable {
    let name: String
}

struct Chips<Item: Hashable, Row: View>: View {
    let items: [Item]
    @ViewBuilder let row: (Item) -> Row

    var body: some View {
        HStack { ForEach(items, id: \.self) { item in row(item) } }
    }
}

struct ContentView: View {
    func measure(build: ([Fruit]) -> Int, items: [Fruit]) -> Int { build(items) }
    func measure(build: ([Int]) -> Int, items: [Int]) -> Int { build(items) }

    var body: some View {
        VStack {
            Text("\(measure(build: { list in let chips = Chips(items: list) { _ in Text("x") }; return chips.items.count }, items: [1, 2]))")
            Chips(items: [3, 4]) { Text("\($0)") }
        }
        .frame(width: 200)
    }
}
