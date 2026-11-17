struct Item {
    var name: String
    var done: Bool
}

var items = [Item(name: "a", done: false), Item(name: "b", done: true), Item(name: "c", done: false)]
for index in items.indices {
    items[index].name += "!"
    if index == 0 {
        items.append(Item(name: "d", done: true))
    }
}
print(items.map(\.name))
let open = items.indices.filter { !items[$0].done }
print(open)
let range = items.indices
print(range.count, range.contains(3), range.contains(4))
let empty: [Int] = []
print(empty.indices.isEmpty, empty.indices.count)
print(items.indices.map { items[$0].done })
