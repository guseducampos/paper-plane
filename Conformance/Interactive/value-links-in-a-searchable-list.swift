import SwiftUI

struct Item: Identifiable, Hashable {
    let id: Int
    let name: String
}

struct ContentView: View {
    @State private var search = ""
    let items = [Item(id: 1, name: "One"), Item(id: 2, name: "Two"), Item(id: 3, name: "Three")]

    var body: some View {
        NavigationStack {
            List(items) { item in
                NavigationLink(value: item) {
                    Text(item.name)
                }
            }
            .searchable(text: $search)
            .navigationDestination(for: Item.self) { item in
                Text("Detail \(item.name)")
            }
        }
        .frame(width: 300, height: 200)
    }
}
