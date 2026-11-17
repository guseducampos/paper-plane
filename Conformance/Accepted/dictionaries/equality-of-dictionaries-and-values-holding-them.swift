enum Donut: String, CaseIterable {
    case glazed, chocolate, lemon
}

struct Order: Identifiable, Hashable {
    let id: Int
    let items: [Donut: Int]
    var notes: [String: [String]] = [:]
}

let a = ["x": 1, "y": 2]
var b = ["y": 2]
b["x"] = 1
print(a == b, a != b, a == ["x": 1], a == ["x": 1, "y": 3], [String: Int]() == [:])
let orders = [
    Order(id: 1, items: [.glazed: 3, .lemon: 1]),
    Order(id: 2, items: [.chocolate: 6]),
    Order(id: 3, items: [.lemon: 1, .glazed: 3]),
]
let probe = Order(id: 3, items: [.glazed: 3, .lemon: 1])
print(orders.firstIndex(of: probe) ?? -1, orders.contains(probe))
print(orders[0] == Order(id: 1, items: [.lemon: 1, .glazed: 3]), orders[0] == orders[2])
var tagged = orders[1]
tagged.notes["box"] = ["red"]
print(tagged == orders[1], tagged.notes == ["box": ["red"]])
let nested: [[String: Int]] = [["a": 1], ["b": 2]]
print(nested == [["a": 1], ["b": 2]], nested.contains(["b": 2]))
let optional: [Int: String]? = [1: "one"]
print(optional == [1: "one"], optional == nil)
let unique = Set(orders.map(\.items.count))
print(unique.sorted())
var seen: Set<Order> = []
for order in orders + [probe] {
    seen.insert(order)
}
print(seen.count)
