import Charts
import SwiftUI

enum Category: String, CaseIterable, Identifiable {
    case food = "Food"
    case travel = "Travel"
    case home = "Home"
    case fun = "Fun"

    var id: String { rawValue }

    var color: Color {
        switch self {
        case .food: return .orange
        case .travel: return .blue
        case .home: return .green
        case .fun: return .pink
        }
    }

    var icon: String {
        switch self {
        case .food: return "fork.knife"
        case .travel: return "tram.fill"
        case .home: return "house.fill"
        case .fun: return "gamecontroller.fill"
        }
    }
}

struct Expense: Identifiable {
    let id: Int
    let title: String
    let amount: Double
    let category: Category
}

struct SummaryCard: View {
    let title: String
    let value: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.title3.bold())
                .foregroundStyle(tint)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(tint.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}

struct ExpenseRow: View {
    let expense: Expense

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: expense.category.icon)
                .foregroundStyle(expense.category.color)
                .frame(width: 24)
            VStack(alignment: .leading) {
                Text(expense.title)
                Text(expense.category.rawValue)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text("$\(expense.amount, specifier: "%.2f")")
                .monospacedDigit()
        }
    }
}

func total(_ items: [Expense]) -> Double {
    items.reduce(0) { $0 + $1.amount }
}

struct ContentView: View {
    let expenses = [
        Expense(id: 1, title: "Groceries", amount: 54.2, category: .food),
        Expense(id: 2, title: "Train pass", amount: 23.0, category: .travel),
        Expense(id: 3, title: "Desk lamp", amount: 89.9, category: .home),
        Expense(id: 4, title: "Dinner out", amount: 41.5, category: .food),
        Expense(id: 5, title: "Concert", amount: 65.0, category: .fun),
        Expense(id: 6, title: "Taxi", amount: 18.4, category: .travel),
    ]

    var largest: Expense? {
        expenses.max { $0.amount < $1.amount }
    }

    func spent(on category: Category) -> Double {
        total(expenses.filter { $0.category == category })
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Expenses")
                .font(.largeTitle.bold())
            HStack {
                SummaryCard(title: "Total", value: "$\(Int(total(expenses)))", tint: .blue)
                SummaryCard(title: "Items", value: "\(expenses.count)", tint: .purple)
                if let largest {
                    SummaryCard(title: "Largest", value: largest.title, tint: largest.category.color)
                }
            }
            Chart {
                ForEach(Category.allCases) { category in
                    BarMark(
                        x: .value("Category", category.rawValue),
                        y: .value("Amount", spent(on: category))
                    )
                    .foregroundStyle(category.color)
                }
            }
            .frame(height: 140)
            Divider()
            ForEach(expenses.sorted { $0.amount > $1.amount }) { expense in
                ExpenseRow(expense: expense)
            }
        }
        .padding()
        .frame(width: 380)
    }
}
