import SwiftUI

struct Scale<Item, Row: View>: View {
    let first: Item
    let rest: [Item]
    @ViewBuilder let row: (Item) -> Row

    var body: some View {
        VStack {
            row(first)
            ForEach(0..<rest.count, id: \.self) { index in row(rest[index]) }
        }
    }
}

struct ContentView: View {
    let measured = 4.5

    var body: some View {
        VStack {
            Scale(first: 1, rest: [2.5]) { Text("\($0)") }
            Scale(first: 1, rest: [2, 3]) { Text("\($0)") }
            Scale(first: 7, rest: [measured]) { Text("\($0)") }
        }
        .frame(width: 200)
    }
}
