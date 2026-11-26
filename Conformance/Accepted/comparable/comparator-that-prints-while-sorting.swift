struct Item: Comparable {
    let value: Int

    static func < (lhs: Item, rhs: Item) -> Bool {
        print("compare", lhs.value, rhs.value)
        return lhs.value < rhs.value
    }
}

let items = [5, 1, 4, 2, 3, 9, 7, 8, 6, 0].map { Item(value: $0) }
print(items.sorted().map(\.value))
print(items.sorted { $0.value > $1.value }.map(\.value))
