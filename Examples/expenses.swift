import Charts
import SwiftUI

enum Category: String, CaseIterable, Identifiable {
    case food = "Food"
    case transport = "Transport"
    case home = "Home"
    case fun = "Fun"
    case health = "Health"

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .food: "fork.knife"
        case .transport: "car.fill"
        case .home: "house.fill"
        case .fun: "gamecontroller.fill"
        case .health: "heart.fill"
        }
    }

    var color: Color {
        switch self {
        case .food: .orange
        case .transport: .blue
        case .home: .brown
        case .fun: .purple
        case .health: .red
        }
    }
}

struct Expense: Identifiable {
    let id: Int
    var title: String
    var amount: Double
    var category: Category

    static let samples = [
        Expense(id: 1, title: "Groceries", amount: 82.40, category: .food),
        Expense(id: 2, title: "Train pass", amount: 64, category: .transport),
        Expense(id: 3, title: "Rent", amount: 950, category: .home),
        Expense(id: 4, title: "Concert", amount: 45, category: .fun),
        Expense(id: 5, title: "Pharmacy", amount: 18.75, category: .health),
        Expense(id: 6, title: "Lunch", amount: 14.20, category: .food),
    ]
}

struct CategoryTotal: Identifiable {
    let category: Category
    let total: Double

    var id: String { category.rawValue }
}

func totals(of expenses: [Expense]) -> [CategoryTotal] {
    let grouped = Dictionary(grouping: expenses, by: \.category)
    return Category.allCases.compactMap { category in
        guard let items = grouped[category] else { return nil }
        return CategoryTotal(category: category, total: items.reduce(0) { $0 + $1.amount })
    }
    .sorted { $0.total > $1.total }
}

struct SummaryView: View {
    let expenses: [Expense]
    let budget: Double
    @State private var showsChart = true

    var total: Double { expenses.reduce(0) { $0 + $1.amount } }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Spent this month").font(.headline).foregroundStyle(.secondary)
                    Text(total.formatted(.currency(code: "USD")))
                        .font(.system(size: 40, weight: .bold, design: .rounded))
                    ProgressView(value: min(total, budget), total: budget) {
                        Text("Budget \(budget.formatted(.currency(code: "USD")))")
                    }
                    .tint(total > budget ? .red : .green)
                }
                Toggle("Show chart", isOn: $showsChart)
                if showsChart {
                    Chart(totals(of: expenses)) { entry in
                        BarMark(x: .value("Total", entry.total), y: .value("Category", entry.category.rawValue))
                            .foregroundStyle(by: .value("Category", entry.category.rawValue))
                    }
                    .chartLegend(.hidden)
                    .frame(height: 180)
                }
                ForEach(totals(of: expenses)) { entry in
                    HStack {
                        Label(entry.category.rawValue, systemImage: entry.category.symbol)
                            .foregroundStyle(entry.category.color)
                        Spacer()
                        Text(entry.total.formatted(.currency(code: "USD"))).monospacedDigit()
                    }
                }
            }
            .padding()
        }
    }
}

struct AddExpenseView: View {
    @Binding var expenses: [Expense]
    @State private var title = ""
    @State private var amount = 0.0
    @State private var category = Category.food

    var body: some View {
        Form {
            Section("New Expense") {
                TextField("What was it?", text: $title)
                TextField("Amount", value: $amount, format: .number)
                Picker("Category", selection: $category) {
                    ForEach(Category.allCases) { category in
                        Text(category.rawValue).tag(category)
                    }
                }
                Button("Add Expense") {
                    let next = (expenses.map(\.id).max() ?? 0) + 1
                    expenses.insert(Expense(id: next, title: title, amount: amount, category: category), at: 0)
                    title = ""
                    amount = 0
                }
                .disabled(title.isEmpty || amount <= 0)
            }
            Section("Recent") {
                ForEach(expenses.prefix(5)) { expense in
                    HStack {
                        Image(systemName: expense.category.symbol).foregroundStyle(expense.category.color)
                        Text(expense.title)
                        Spacer()
                        Text(expense.amount.formatted(.currency(code: "USD")))
                    }
                }
            }
        }
    }
}

struct SettingsView: View {
    @Binding var budget: Double
    @Binding var expenses: [Expense]
    @State private var showCents = true

    var body: some View {
        Form {
            Stepper("Monthly budget: \(Int(budget))", value: $budget, in: 100...10_000, step: 100)
            Toggle("Show cents", isOn: $showCents)
            Button("Clear All Expenses", role: .destructive) {
                expenses.removeAll()
            }
        }
    }
}

struct ContentView: View {
    @State private var expenses = Expense.samples
    @State private var budget = 1500.0

    var body: some View {
        TabView {
            Tab("Summary", systemImage: "chart.bar") {
                SummaryView(expenses: expenses, budget: budget)
            }
            Tab("Add", systemImage: "plus.circle") {
                AddExpenseView(expenses: $expenses)
            }
            Tab("Settings", systemImage: "gear") {
                SettingsView(budget: $budget, expenses: $expenses)
            }
        }
        .frame(minWidth: 520, minHeight: 600)
    }
}
