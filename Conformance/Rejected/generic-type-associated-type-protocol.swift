protocol Container {
    associatedtype Item
    var items: [Item] { get }
}

struct Shelf<Item>: Container {
    let items: [Item]
}

let shelf: Shelf<Int> = Shelf(items: [1])
print(shelf.items.count)
