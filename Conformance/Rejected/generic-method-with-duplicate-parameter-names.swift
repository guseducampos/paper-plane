struct Store {
    func keep<Item, Item>(_ value: Item) -> Int {
        1
    }
}

print(Store().keep(1))
