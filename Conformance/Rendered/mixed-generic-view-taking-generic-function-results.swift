import SwiftUI

func identity<T>(_ value: T) -> T { value }

func pair<T>(_ value: T) -> [T] { [value, value] }

struct Wrap<Item, Row: View>: View {
    let item: Item
    @ViewBuilder let row: (Item) -> Row

    var body: some View { row(item) }
}

struct ContentView: View {
    var body: some View {
        VStack {
            Wrap(item: identity(1)) { Text("\($0)") }
            Wrap(item: pair(identity("a"))) { Text($0.joined(separator: ",")) }
            Wrap(item: identity(Wrap(item: 2) { _ in Text("inner") }.item)) { Text("\($0 + 1)") }
        }
        .frame(width: 200)
    }
}
