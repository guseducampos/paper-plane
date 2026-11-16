struct Expense {
    let category: String
    let amount: Int
}

let expenses = [
    Expense(category: "food", amount: 12),
    Expense(category: "rent", amount: 900),
    Expense(category: "food", amount: 30),
    Expense(category: "fun", amount: 20),
]

let byCategory = Dictionary(grouping: expenses, by: \.category)
print(byCategory.keys.sorted(), byCategory["food"]?.map(\.amount) ?? [])
let byFirstLetter = Dictionary(grouping: expenses) { $0.category.prefix(1) == "f" }
print(byFirstLetter[true]?.count ?? 0, byFirstLetter[false]?.count ?? 0)
let totals = expenses.reduce(into: [:]) { totals, expense in
    totals[expense.category, default: 0] += expense.amount
}
print(totals.sorted { $0.key < $1.key }.map { "\($0.key) \($0.value)" })
let tally = expenses.reduce(into: [String: Int]()) { $0[$1.category, default: 0] += 1 }
print(tally["food"] ?? 0)
let names = expenses.reduce(into: [String]()) { result, expense in
    if !result.contains(expense.category) {
        result.append(expense.category)
    }
}
print(names)
print([1, 2, 3].reduce(into: 0) { $0 += $1 }, Set([4, 5]).reduce(into: 0) { total, value in total += value })

enum Kind: String, CaseIterable {
    case fruit, vegetable
}

struct Point: Hashable {
    let x: Int
    let y: Int
}

var stock: [Kind: Int] = [.fruit: 3]
stock[.vegetable, default: 0] += 2
print(Kind.allCases.map { stock[$0] ?? 0 })
var grid: [Point: String] = [Point(x: 0, y: 0): "origin"]
grid[Point(x: 1, y: 2)] = "far"
print(grid[Point(x: 0, y: 0)] ?? "", grid[Point(x: 1, y: 2)] ?? "", grid.count)
var flags: [Bool: Int] = [true: 1]
flags[false] = 0
print(flags.count)

struct Inventory {
    var items: [String: Int] = [:]

    mutating func add(_ name: String, count: Int) {
        items[name, default: 0] += count
    }
}

var inventory = Inventory()
inventory.add("apple", count: 2)
inventory.add("apple", count: 3)
inventory.add("pear", count: 1)
print(inventory.items["apple"] ?? 0, inventory.items.count)
