import SwiftUI
import Charts

enum ExpenseCategory: String, CaseIterable, Identifiable {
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
        case .health: .pink
        }
    }
}

struct Expense: Identifiable, Hashable {
    let id = UUID()
    var title: String
    var amount: Double
    var category: ExpenseCategory
    var date: Date
}

@MainActor
@Observable
final class ExpenseStore {
    var expenses: [Expense] = [
        Expense(title: "Groceries", amount: 64.20, category: .food, date: Date(timeIntervalSince1970: 1_700_000_000).addingTimeInterval(-86_400)),
        Expense(title: "Train pass", amount: 45.00, category: .transport, date: Date(timeIntervalSince1970: 1_700_000_000).addingTimeInterval(-86_400 * 2)),
        Expense(title: "Rent share", amount: 720.00, category: .home, date: Date(timeIntervalSince1970: 1_700_000_000).addingTimeInterval(-86_400 * 5)),
        Expense(title: "Concert", amount: 38.50, category: .fun, date: Date(timeIntervalSince1970: 1_700_000_000).addingTimeInterval(-86_400 * 3)),
        Expense(title: "Pharmacy", amount: 12.75, category: .health, date: Date(timeIntervalSince1970: 1_700_000_000).addingTimeInterval(-86_400 * 4)),
        Expense(title: "Lunch", amount: 14.30, category: .food, date: Date(timeIntervalSince1970: 1_700_000_000)),
    ]

    var total: Double { expenses.reduce(0) { $0 + $1.amount } }

    var totalsByCategory: [(category: ExpenseCategory, total: Double)] {
        Dictionary(grouping: expenses, by: \.category)
            .map { (category: $0.key, total: $0.value.reduce(0) { $0 + $1.amount }) }
            .sorted { $0.total > $1.total }
    }

    func add(_ expense: Expense) {
        expenses.append(expense)
    }

    func delete(at offsets: IndexSet, in list: [Expense]) {
        let ids = offsets.map { list[$0].id }
        expenses.removeAll { ids.contains($0.id) }
    }
}

struct SummaryView: View {
    @Environment(ExpenseStore.self) private var store
    @AppStorage("currencyCode") private var currencyCode = "USD"
    @AppStorage("monthlyBudget") private var monthlyBudget = 1_200.0

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Spent this month")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Text(store.total, format: .currency(code: currencyCode))
                            .font(.largeTitle.bold())
                        Gauge(value: min(store.total, monthlyBudget), in: 0...monthlyBudget) {
                            Text("Budget")
                        } currentValueLabel: {
                            Text(monthlyBudget - store.total, format: .currency(code: currencyCode))
                        }
                        .tint(store.total > monthlyBudget ? .red : .green)
                    }
                    .padding(.vertical, 4)
                }
                Section("By Category") {
                    Chart(store.totalsByCategory, id: \.category) { item in
                        SectorMark(angle: .value("Total", item.total), innerRadius: .ratio(0.55), angularInset: 1.5)
                            .foregroundStyle(by: .value("Category", item.category.rawValue))
                            .cornerRadius(3)
                    }
                    .frame(height: 220)
                    .padding(.vertical)
                    ForEach(store.totalsByCategory, id: \.category) { item in
                        HStack {
                            Label(item.category.rawValue, systemImage: item.category.symbol)
                                .foregroundStyle(item.category.color)
                            Spacer()
                            Text(item.total, format: .currency(code: currencyCode))
                                .monospacedDigit()
                        }
                    }
                }
            }
            .navigationTitle("Summary")
        }
    }
}

struct AddExpenseView: View {
    @Environment(ExpenseStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @AppStorage("currencyCode") private var currencyCode = "USD"
    @State private var title = ""
    @State private var amount: Double?
    @State private var category: ExpenseCategory = .food
    @State private var date = Date(timeIntervalSince1970: 1_700_000_000)

    var body: some View {
        NavigationStack {
            Form {
                TextField("Title", text: $title)
                TextField("Amount", value: $amount, format: .currency(code: currencyCode))
                    .keyboardType(.decimalPad)
                Picker("Category", selection: $category) {
                    ForEach(ExpenseCategory.allCases) { category in
                        Label(category.rawValue, systemImage: category.symbol).tag(category)
                    }
                }
                DatePicker("Date", selection: $date, displayedComponents: .date)
            }
            .navigationTitle("New Expense")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        store.add(Expense(title: title, amount: amount ?? 0, category: category, date: date))
                        dismiss()
                    }
                    .disabled(title.isEmpty || (amount ?? 0) <= 0)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}

struct ExpensesListView: View {
    @Environment(ExpenseStore.self) private var store
    @AppStorage("currencyCode") private var currencyCode = "USD"
    @State private var isAdding = false

    var sorted: [Expense] { store.expenses.sorted { $0.date > $1.date } }

    var body: some View {
        NavigationStack {
            List {
                ForEach(sorted) { expense in
                    HStack {
                        Image(systemName: expense.category.symbol)
                            .foregroundStyle(.white)
                            .frame(width: 32, height: 32)
                            .background(expense.category.color.gradient, in: .rect(cornerRadius: 8))
                        VStack(alignment: .leading) {
                            Text(expense.title)
                            Text(expense.date, format: .dateTime.month().day())
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text(expense.amount, format: .currency(code: currencyCode))
                            .monospacedDigit()
                    }
                }
                .onDelete { offsets in
                    store.delete(at: offsets, in: sorted)
                }
            }
            .navigationTitle("Expenses")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Add", systemImage: "plus") { isAdding = true }
                }
                ToolbarItem(placement: .topBarLeading) {
                    EditButton()
                }
            }
            .sheet(isPresented: $isAdding) {
                AddExpenseView()
            }
        }
    }
}

struct SettingsView: View {
    @AppStorage("currencyCode") private var currencyCode = "USD"
    @AppStorage("monthlyBudget") private var monthlyBudget = 1_200.0

    var body: some View {
        NavigationStack {
            Form {
                Picker("Currency", selection: $currencyCode) {
                    ForEach(["USD", "EUR", "GBP", "JPY"], id: \.self) { code in
                        Text(code).tag(code)
                    }
                }
                Stepper(value: $monthlyBudget, in: 100...10_000, step: 100) {
                    LabeledContent("Monthly budget", value: monthlyBudget, format: .currency(code: currencyCode))
                }
            }
            .navigationTitle("Settings")
        }
    }
}

struct ContentView: View {
    @State private var store = ExpenseStore()

    var body: some View {
        TabView {
            Tab("Summary", systemImage: "chart.pie.fill") {
                SummaryView()
            }
            Tab("Expenses", systemImage: "list.bullet") {
                ExpensesListView()
            }
            Tab("Settings", systemImage: "gearshape") {
                SettingsView()
            }
        }
        .environment(store)
    }
}
