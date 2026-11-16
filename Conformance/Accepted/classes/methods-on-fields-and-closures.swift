struct Item: Identifiable {
    let id: Int
    var name: String
    var done = false
}

final class Store: Identifiable {
    let id = 1
    var items: [Item] = []
    var selected: Int?
    private var nextID = 1

    var pending: [Item] { items.filter { !$0.done } }

    func add(_ name: String) -> Int {
        let item = Item(id: nextID, name: name)
        nextID += 1
        items.append(item)
        return item.id
    }

    func toggle(_ id: Int) {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return }
        items[index].done.toggle()
    }

    func removeDone() {
        items.removeAll { $0.done }
    }

    func rename(_ id: Int, to name: String) {
        if let index = items.firstIndex(where: { $0.id == id }) {
            items[index].name = name
        }
    }

    static func sample() -> Store {
        let store = Store()
        _ = store.add("milk")
        _ = store.add("bread")
        _ = store.add("eggs")
        return store
    }
}

let store = Store.sample()
store.toggle(2)
print(store.pending.map(\.name), store.items.count)
store.rename(1, to: "oat milk")
store.removeDone()
print(store.items.map(\.name))
store.selected = store.add("jam")
print(store.selected ?? -1, store.items.last?.name ?? "")
let action = { _ = store.add("tea") }
action()
print(store.items.count, store.id)
store.items.sort { $0.name < $1.name }
print(store.items.map(\.name))
var count = 0
for item in store.items where !item.done {
    count += item.id
}
print(count)
