import SwiftUI

struct Item: Identifiable, Hashable {
    let id: Int
    let name: String
}

struct ContentView: View {
    let items = [Item(id: 1, name: "One"), Item(id: 2, name: "Two"), Item(id: 3, name: "Three")]

    var body: some View {
        NavigationStack {
            List(items) { item in
                NavigationLink(value: item) {
                    HStack {
                        Text(item.name)
                        Spacer(minLength: 120)
                        Text("#\(item.id)")
                    }
                }
            }
            .navigationDestination(for: Item.self) { item in
                Text("Detail \(item.name)")
            }
        }
        .frame(width: 300, height: 200)
    }
}
