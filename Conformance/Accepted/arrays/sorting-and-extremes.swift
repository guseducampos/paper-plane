struct Item {
    let name: String
    let score: Int
    let weight: Double
}

let numbers = [5, 3, 9, 1, 3, 7]
print(numbers.sorted())
print(numbers.sorted(by: >))
print(numbers.sorted { $0 % 3 < $1 % 3 })
print(numbers.max() ?? -1, numbers.min() ?? -1)
print(["pear", "apple", "fig"].sorted())
print([2.5, -1.0, 0.5].sorted(by: <))
let empty: [Int] = []
print(empty.sorted(), empty.max() == nil, empty.min() == nil)

let items = [
    Item(name: "a", score: 2, weight: 1.5),
    Item(name: "b", score: 9, weight: 0.5),
    Item(name: "c", score: 2, weight: 3.0),
    Item(name: "d", score: 9, weight: 2.0),
]
for item in items.sorted(by: { $0.score > $1.score }) {
    print(item.name)
}
print(items.max(by: { $0.score < $1.score })?.name ?? "none")
print(items.min(by: { $0.score < $1.score })?.name ?? "none")
print(items.max { $0.weight < $1.weight }?.name ?? "none")
var calls = 0
let ordered = numbers.sorted { left, right in
    calls += 1
    return left < right
}
print(ordered, calls > 0)
