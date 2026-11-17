struct Pair<T: Equatable> {
    let a: T
    let b: T

    func same() -> Bool {
        a == b
    }

    func differs() -> Bool {
        a != b
    }
}

struct Bag<Element: Hashable> {
    var items: Set<Element> = []
    var counts: [Element: Int] = [:]

    mutating func add(_ item: Element) {
        items.insert(item)
        counts[item, default: 0] += 1
    }

    func contains(_ item: Element) -> Bool {
        items.contains(item)
    }
}

struct Row<Value: Identifiable> {
    let value: Value

    func matches(_ other: Value) -> Bool {
        value.id == other.id
    }
}

struct Item: Identifiable {
    let id: Int
    let name: String
}

struct Holder<Value: Equatable>: Equatable {
    let value: Value
    let label: String
}

let pair: Pair<String> = Pair(a: "x", b: "x")
print(pair.same(), pair.differs())
var bag: Bag<Int> = Bag()
bag.add(3)
bag.add(3)
bag.add(4)
print(bag.items.count, bag.counts[3] ?? 0, bag.contains(4), bag.contains(5))
let row: Row<Item> = Row(value: Item(id: 1, name: "a"))
print(row.matches(Item(id: 1, name: "b")), row.matches(Item(id: 2, name: "a")))
let first: Holder<Int> = Holder(value: 1, label: "one")
let second: Holder<Int> = Holder(value: 1, label: "one")
print(first == second)
