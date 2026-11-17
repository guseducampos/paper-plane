struct Page<Item> {
    var items: [Item]
    var number: Int

    var count: Int {
        items.count
    }

    mutating func append(_ item: Item) {
        items.append(item)
    }

    func first() -> Item? {
        items.first
    }
}

struct Pair<First, Second> {
    let first: First
    let second: Second
}

var names = Page<String>(items: ["a"], number: 1)
names.append("b")
print(names.count, names.first() ?? "none", names.number)

var scores: Page<Int> = Page<Int>(items: [], number: 2)
scores.append(10)
scores.append(20)
print(scores.items.reduce(0, +), scores.number)

let pair: Pair<String, Page<Int>> = Pair(first: "scores", second: scores)
print(pair.first, pair.second.count)

func total(of page: Page<Int>) -> Int {
    page.items.reduce(0, +)
}
print(total(of: scores))
