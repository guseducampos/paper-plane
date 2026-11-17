struct Box<Value> {
    let value: Value
}

struct Shelf {
    struct Item {
        let name: String
    }

    let label: String
}

extension Shelf {
    func boxed() -> Box<Item> {
        Box(value: Item(name: label))
    }
}

let shelf = Shelf(label: "top")
print(shelf.boxed().value.name)
