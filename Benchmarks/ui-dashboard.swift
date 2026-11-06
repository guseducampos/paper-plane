import Charts
import SwiftUI

enum Period {
    case week
    case month
    case year
}

struct Transaction {
    let id: Int
    let title: String
    let category: String
    let amount: Double
}

func makeTransactions(count: Int, seed: Int) -> [Transaction] {
    let titles = ["Coffee", "Groceries", "Rent", "Taxi", "Books", "Cinema", "Pharmacy", "Lunch", "Gym", "Music"]
    let categories = ["Food", "Home", "Travel", "Leisure", "Health"]
    var result: [Transaction] = []
    var index = 0
    while index < count {
        let title = titles[(index + seed) % titles.count]
        let category = categories[(index * 3 + seed) % categories.count]
        let amount = Double((index * 37 + seed * 11) % 400) / 4 + 2
        result.append(Transaction(id: index, title: title, category: category, amount: amount))
        index += 1
    }
    return result
}

func totals(for period: Period) -> [Double] {
    var values: [Double] = []
    var count = 12
    switch period {
    case .week: count = 7
    case .month: count = 30
    case .year: count = 12
    }
    var index = 0
    while index < count {
        values.append(Double((index * 53 + count * 7) % 90) + 10)
        index += 1
    }
    return values
}

func matching(_ items: [Transaction], query: String) -> [Transaction] {
    if query.isEmpty { return items }
    let needle = query.lowercased()
    var result: [Transaction] = []
    for item in items {
        if item.title.lowercased().hasPrefix(needle) || item.category.lowercased().hasPrefix(needle) {
            result.append(item)
        }
    }
    return result
}

func sum(_ values: [Double]) -> Double {
    var total = 0.0
    for value in values {
        total += value
    }
    return total
}

struct StatCard: View {
    let title: String
    let value: Double
    let icon: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Image(systemName: icon)
                        .foregroundStyle(.blue)
                    Text(title)
                        .font(.caption)
                        .foregroundStyle(.gray)
                }
                Text("\(value)")
                    .font(.title3)
                    .bold()
        }
        .frame(width: 140, alignment: .leading)
        .padding(8)
        .border(.gray)
    }
}

struct TransactionRow: View {
    let transaction: Transaction
    @State private var isFlagged = false

    var body: some View {
        HStack {
            Image(systemName: "creditcard")
                .foregroundStyle(.orange)
            VStack(alignment: .leading) {
                Text(transaction.title)
                    .font(.headline)
                Text(transaction.category)
                    .font(.caption)
                    .foregroundStyle(.gray)
            }
            Spacer()
            Text("\(transaction.amount)")
                .monospacedDigit()
            Button("Flag") { isFlagged = !isFlagged }
            if isFlagged {
                Image(systemName: "flag.fill")
                    .foregroundStyle(.red)
            }
        }
        .padding(.vertical, 2)
    }
}

struct ContentView: View {
    @State private var period = Period.week
    @State private var query = ""
    @State private var showsChart = true
    @State private var selected: String? = nil
    let transactions = makeTransactions(count: 120, seed: 3)

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Spending")
                    .font(.largeTitle)
                    .bold()
                Spacer()
                Button("Next period") {
                    switch period {
                    case .week:
                        period = .month
                        selected = "month"
                    case .month:
                        period = .year
                        selected = "year"
                    case .year:
                        period = .week
                        selected = nil
                    }
                }
            }
            HStack {
                StatCard(title: "Total", value: sum(totals(for: period)), icon: "sum")
                StatCard(title: "Items", value: Double(transactions.count), icon: "list.bullet")
                StatCard(title: "Largest", value: 101.75, icon: "arrow.up")
            }
            Toggle("Show chart", isOn: $showsChart)
            if showsChart {
                switch period {
                case .week, .month:
                    Chart {
                        ForEach(totals(for: period).indices, id: \.self) { index in
                            BarMark(x: .value("Day", index), y: .value("Amount", totals(for: period)[index]))
                                .foregroundStyle(.blue)
                        }
                    }
                    .frame(height: 160)
                case .year:
                    Chart {
                        ForEach(totals(for: period).indices, id: \.self) { index in
                            LineMark(x: .value("Month", index), y: .value("Amount", totals(for: period)[index]))
                            PointMark(x: .value("Month", index), y: .value("Amount", totals(for: period)[index]))
                        }
                    }
                    .frame(height: 160)
                }
            }
            TextField("Search", text: $query)
            if let selected {
                Text("Selected \(selected)")
                    .italic()
            }
            ScrollView {
                VStack(alignment: .leading) {
                    ForEach(matching(transactions, query: query), id: \.id) { transaction in
                        TransactionRow(transaction: transaction)
                    }
                }
            }
            .frame(height: 300)
        }
        .padding()
        .frame(width: 560)
    }
}
