import SwiftUI

struct Item: Identifiable, Hashable {
    let name: String
    var id: Self { self }
}

struct ContentView: View {
    let items = [Item(name: "a")]

    var body: some View {
        ForEach(items) { item in
            Text(item.name)
        }
    }
}
