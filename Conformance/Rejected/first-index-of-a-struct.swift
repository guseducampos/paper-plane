struct Item {
    let score: Int
}

let items = [Item(score: 1)]
print(items.firstIndex(of: Item(score: 1)) ?? -1)
