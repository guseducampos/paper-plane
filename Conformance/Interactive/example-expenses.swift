import SwiftUI
import Charts

enum Category: String, CaseIterable, Identifiable, Codable {
    case food = "Food"
    case transport = "Transport"
    case home = "Home"
    case fun = "Fun"
    case health = "Health"

    var id: Self { self }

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

struct Expense: Identifiable, Codable {
    var id = UUID()
    var title: String
    var amount: Double
    var category: Category
    var date: Date
}

@Observable
final class ExpenseStore {
    var expenses: [Expense] = []
    var currency = "USD"
    var monthlyBudget = 1500.0

    init() {
        let start = Calendar.current.startOfDay(for: Date(timeIntervalSince1970: 1_700_000_000))
        expenses = [
            Expense(title: "Groceries", amount: 82.40, category: .food, date: start),
            Expense(title: "Train pass", amount: 64, category: .transport, date: start.addingTimeInterval(-86400)),
            Expense(title: "Rent", amount: 950, category: .home, date: start.addingTimeInterval(-86400 * 3)),
            Expense(title: "Concert", amount: 45, category: .fun, date: start.addingTimeInterval(-86400 * 4)),
            Expense(title: "Pharmacy", amount: 18.75, category: .health, date: start.addingTimeInterval(-86400 * 5)),
            Expense(title: "Lunch", amount: 14.20, category: .food, date: start.addingTimeInterval(-86400 * 5)),
        ]
    }

    var total: Double { expenses.reduce(0) { $0 + $1.amount } }

    var totalsByCategory: [(category: Category, total: Double)] {
        Dictionary(grouping: expenses, by: \.category)
            .map { (category: $0.key, total: $0.value.reduce(0) { $0 + $1.amount }) }
            .sorted { $0.total > $1.total }
    }

    func add(_ expense: Expense) {
        expenses.append(expense)
        expenses.sort { $0.date > $1.date }
    }
}

struct AddExpenseView: View {
    let store: ExpenseStore
    @State private var title = ""
    @State private var amount: Double?
    @State private var category = Category.food
    @State private var date = Date(timeIntervalSince1970: 1_700_000_000)
    @FocusState private var titleFocused: Bool

    var body: some View {
        Form {
            Section("New Expense") {
                TextField("What was it?", text: $title)
                    .focused($titleFocused)
                TextField("Amount", value: $amount, format: .currency(code: store.currency))
                Picker("Category", selection: $category) {
                    ForEach(Category.allCases) { category in
                        Label(category.rawValue, systemImage: category.symbol).tag(category)
                    }
                }
                DatePicker("Date", selection: $date, displayedComponents: .date)
            }
            Section {
                Button("Add Expense") {
                    guard let amount else { return }
                    store.add(Expense(title: title, amount: amount, category: category, date: date))
                    title = ""
                    self.amount = nil
                    titleFocused = true
                }
                .disabled(title.isEmpty || amount == nil)
            }
            Section("Recent") {
                ForEach(store.expenses.prefix(5)) { expense in
                    HStack {
                        Image(systemName: expense.category.symbol).foregroundStyle(expense.category.color)
                        Text(expense.title)
                        Spacer()
                        Text(expense.amount, format: .currency(code: store.currency))
                    }
                }
            }
        }
        .formStyle(.grouped)
    }
}

struct SummaryView: View {
    let store: ExpenseStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading) {
                    Text("Spent this month").font(.headline).foregroundStyle(.secondary)
                    Text(store.total, format: .currency(code: store.currency))
                        .font(.system(size: 40, weight: .bold, design: .rounded))
                    Gauge(value: min(store.total, store.monthlyBudget), in: 0...store.monthlyBudget) {
                        Text("Budget")
                    } currentValueLabel: {
                        Text("\(Int(store.total / store.monthlyBudget * 100))%")
                    }
                    .tint(store.total > store.monthlyBudget ? .red : .green)
                }
                Chart(store.totalsByCategory, id: \.category) { entry in
                    SectorMark(angle: .value("Total", entry.total), innerRadius: .ratio(0.6))
                        .foregroundStyle(entry.category.color)
                }
                .frame(height: 200)
                ForEach(store.totalsByCategory, id: \.category) { entry in
                    HStack {
                        Label(entry.category.rawValue, systemImage: entry.category.symbol)
                            .foregroundStyle(entry.category.color)
                        Spacer()
                        Text(entry.total, format: .currency(code: store.currency)).monospacedDigit()
                    }
                }
            }
            .padding()
        }
    }
}

struct SettingsView: View {
    @Bindable var store: ExpenseStore
    @AppStorage("showCents") private var showCents = true

    var body: some View {
        Form {
            Picker("Currency", selection: $store.currency) {
                ForEach(["USD", "EUR", "GBP", "JPY"], id: \.self) { Text($0) }
            }
            LabeledContent("Monthly budget") {
                TextField("Budget", value: $store.monthlyBudget, format: .number)
                    .frame(width: 100)
                    .multilineTextAlignment(.trailing)
            }
            Stepper("Budget: \(Int(store.monthlyBudget))", value: $store.monthlyBudget, in: 100...10_000, step: 100)
            Toggle("Show cents", isOn: $showCents)
            Button("Clear All Expenses", role: .destructive) {
                store.expenses.removeAll()
            }
        }
        .formStyle(.grouped)
    }
}

struct ContentView: View {
    @State private var store = ExpenseStore()
    @State private var tab = 1

    var body: some View {
        TabView(selection: $tab) {
            SummaryView(store: store)
                .tabItem { Label("Summary", systemImage: "chart.pie") }
                .tag(0)
            AddExpenseView(store: store)
                .tabItem { Label("Add", systemImage: "plus.circle") }
                .tag(1)
            SettingsView(store: store)
                .tabItem { Label("Settings", systemImage: "gear") }
                .tag(2)
        }
        .frame(minWidth: 480, minHeight: 520)
    }
}
