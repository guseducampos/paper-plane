import SwiftUI
struct Tree<Item: Identifiable, Row: View>: View {
    let items: [Item]
    let depth: Int
    @ViewBuilder let row: (Item) -> Row
    var body: some View {
        VStack {
            ForEach(items) { item in row(item) }
            if depth > 0 {
                Tree(items: items, depth: depth - 1, row: row)
            }
        }
    }
}
struct Leaf: Identifiable { let id: Int }
struct ContentView: View {
    var body: some View { Tree(items: [Leaf(id: 1)], depth: 1) { Text("\($0.id)") } }
}
