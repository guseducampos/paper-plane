import SwiftUI

enum Category: String, CaseIterable {
    case food = "Food"
    case transport = "Transport"
    case fun = "Fun"
    case bills = "Bills"

    var color: Color {
        switch self {
        case .food: return .orange
        case .transport: return .blue
        case .fun: return .pink
        case .bills: return .gray
        }
    }
}

struct Expense: Identifiable {
    let id = UUID()
    var title: String
    var amount: Double
    var category: Category
}

struct ContentView: View {
    @State private var expenses = [
        Expense(title: "Lunch", amount: 12.5, category: .food),
        Expense(title: "Bus pass", amount: 40, category: .transport),
        Expense(title: "Movie", amount: 15, category: .fun),
        Expense(title: "Electric", amount: 80, category: .bills)
    ]
    @State private var title = ""
    @State private var amount = ""
    @State private var category = Category.food

    var total: Double {
        expenses.reduce(0) { $0 + $1.amount }
    }

    var body: some View {
        VStack {
            Text("Total: $\(total, specifier: "%.2f")")
                .font(.title).bold()
            HStack {
                TextField("Title", text: $title)
                TextField("Amount", text: $amount)
                    .frame(width: 80)
                Picker("", selection: $category) {
                    ForEach(Category.allCases, id: \.self) { c in
                        Text(c.rawValue).tag(c)
                    }
                }
                Button("Add") {
                    if let value = Double(amount) {
                        expenses.insert(Expense(title: title, amount: value, category: category), at: 0)
                        title = ""
                        amount = ""
                    }
                }
            }
            .padding(.horizontal)
            List {
                ForEach(expenses) { e in
                    HStack {
                        Circle().fill(e.category.color).frame(width: 10, height: 10)
                        Text(e.title)
                        Spacer()
                        Text(e.amount, format: .currency(code: "USD"))
                    }
                }
            }
        }
    }
}
