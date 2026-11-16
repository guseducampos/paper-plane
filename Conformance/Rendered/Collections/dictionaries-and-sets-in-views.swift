import SwiftUI

struct Expense: Identifiable {
    let id: Int
    let category: String
    let amount: Double
}

struct ContentView: View {
    let events: [String: [String]] = [
        "Mon": ["Standup", "Gym"],
        "Tue": ["Dentist"],
    ]
    let expenses = [
        Expense(id: 1, category: "Food", amount: 12.5),
        Expense(id: 2, category: "Rent", amount: 900),
        Expense(id: 3, category: "Food", amount: 7.25),
    ]
    @State private var selectedDay = "Mon"
    @State private var hidden: Set<String> = ["Rent"]

    var totals: [String: Double] {
        expenses.reduce(into: [:]) { totals, expense in
            totals[expense.category, default: 0] += expense.amount
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(events.keys.sorted(), id: \.self) { day in
                Text(day).bold(day == selectedDay)
            }
            List(events[selectedDay, default: ["Nothing planned"]], id: \.self) { event in
                Text(event)
            }
            .frame(height: 80)
            ForEach(totals.sorted { $0.key < $1.key }, id: \.key) { category, total in
                if !hidden.contains(category) {
                    Text("\(category): \(total, specifier: "%.2f")")
                }
            }
            Text("\(Dictionary(grouping: expenses, by: \.category).count) categories, \(hidden.count) hidden")
        }
        .padding()
        .frame(width: 300)
    }
}
