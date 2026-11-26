extension Item: Equatable {}

func same(_ a: Item, _ b: Item) -> Bool {
    a == b
}

struct Item {
    let name: String
    let count: Int
}

print(same(Item(name: "a", count: 1), Item(name: "a", count: 1)))
print(Badge(level: 2) == Badge(level: 2))
print(Level.allCases.count)

struct Badge {
    let level: Int
}

enum Level {
    case low, mid, high
}

extension Level: CaseIterable {}
extension Badge: Equatable {}
