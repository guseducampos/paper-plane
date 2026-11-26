struct Item: Comparable {
    let weights: [Int]

    static func < (lhs: Item, rhs: Item) -> Bool {
        lhs.weights[0] < rhs.weights[0]
    }
}

let items = [Item(weights: [3]), Item(weights: [1]), Item(weights: []), Item(weights: [2])]
print("sorting", items.count)
print(items.sorted().map { $0.weights })
