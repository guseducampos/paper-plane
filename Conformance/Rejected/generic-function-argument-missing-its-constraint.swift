struct Item {
    let name: String
}

func contains<T: Equatable>(_ items: [T], _ target: T) -> Bool {
    items.contains(target)
}

print(contains([Item(name: "a")], Item(name: "a")))
