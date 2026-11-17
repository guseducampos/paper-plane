import SwiftUI

enum Category: String, CaseIterable {
    case food, travel, home
}

struct Expense {
    let title: String
    let amount: Double
    let category: Category
}

let expenses = [
    Expense(title: "Lunch", amount: 14.5, category: .food),
    Expense(title: "Train", amount: 45, category: .travel),
    Expense(title: "Groceries", amount: 64.2, category: .food),
    Expense(title: "Lamp", amount: 30, category: .home),
]

func totals() -> [(category: Category, total: Double)] {
    Dictionary(grouping: expenses, by: \.category)
        .map { (category: $0.key, total: $0.value.reduce(0) { $0 + $1.amount }) }
        .sorted { $0.total > $1.total }
}

for entry in totals() {
    print(entry.category.rawValue, entry.total)
}

let counts: [(name: String, count: Int)] = Category.allCases.map { category in
    (name: category.rawValue, count: expenses.filter { $0.category == category }.count)
}
print(counts.map(\.name), counts.map(\.count))

var best = (name: "none", score: 0)
for entry in counts where entry.count > best.score {
    best = (name: entry.name, score: entry.count)
}
print(best.name, best.score)

func summary() -> (title: String, total: Double) {
    (title: "All", total: expenses.reduce(0) { $0 + $1.amount })
}
let result = summary()
print(result.title, result.total)
