import SwiftUI

struct Item {
    let number: Int
}

struct ContentView: View {
    @State private var selected: Item?

    var body: some View {
        NavigationStack {
            Button("Show") { selected = Item(number: 1) }
                .navigationDestination(item: $selected) { item in
                    Text("Item \(item.number)")
                }
        }
    }
}
