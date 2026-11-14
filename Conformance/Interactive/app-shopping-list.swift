import SwiftUI

struct Item: Identifiable {
    let id: Int
    let name: String
    var quantity: Int
}

struct ContentView: View {
    @State private var items = [
        Item(id: 1, name: "Milk", quantity: 1),
        Item(id: 2, name: "Eggs", quantity: 12),
    ]
    @State private var draft = ""
    @State private var nextID = 3
    @State private var sortByName = false

    var shown: [Item] {
        sortByName ? items.sorted { $0.name < $1.name } : items
    }

    func add() {
        let name = draft.isEmpty ? "Item \(nextID)" : draft
        items.insert(Item(id: nextID, name: name, quantity: 1), at: 0)
        nextID += 1
        draft = ""
        print("added \(name), \(items.count) items")
    }

    func removeFirst() {
        guard !items.isEmpty else { return }
        let removed = items.removeFirst()
        print("removed \(removed.name)")
    }

    func bump() {
        if let index = items.firstIndex(where: { $0.name == "Eggs" }) {
            items[index].quantity += 6
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                TextField("New item", text: $draft)
                Button("Add") { add() }
            }
            HStack {
                Button("Remove first") { removeFirst() }
                Button("More eggs") { bump() }
                Button("Sort") { sortByName.toggle() }
            }
            Text("Total: \(items.reduce(0) { $0 + $1.quantity })")
                .font(.headline)
            ForEach(shown) { item in
                HStack {
                    Text(item.name)
                    Spacer()
                    Text("×\(item.quantity)")
                        .monospacedDigit()
                }
            }
        }
        .padding()
        .frame(width: 300)
    }
}
