import SwiftUI

enum Kind: String, CaseIterable {
    case food = "Food"
    case transport = "Transport"
    case home = "Home"

    var symbol: String {
        switch self {
        case .food: "fork.knife"
        case .transport: "car.fill"
        case .home: "house.fill"
        }
    }

    var color: Color {
        switch self {
        case .food: .orange
        case .transport: .blue
        case .home: .brown
        }
    }
}

struct Entry: Identifiable {
    let id: Int
    var title: String
    var amount: Double
    var kind: Kind
    var date: Date
}

struct ContentView: View {
    private let entries = (0..<40).map { index in
        Entry(
            id: index, title: "Entry \(index)", amount: Double(index) * 3.25, kind: Kind.allCases[index % 3],
            date: Date(timeIntervalSince1970: 1_700_000_000).addingTimeInterval(Double(-86_400 * index))
        )
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(entries) { entry in
                    HStack {
                        Image(systemName: entry.kind.symbol)
                            .foregroundStyle(.white)
                            .frame(width: 32, height: 32)
                            .background(entry.kind.color.gradient, in: .rect(cornerRadius: 8))
                        VStack(alignment: .leading) {
                            Text(entry.title)
                            Text(entry.date, format: .dateTime.month().day())
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text(entry.amount, format: .currency(code: "USD"))
                            .monospacedDigit()
                    }
                }
            }
            .navigationTitle("Entries")
        }
    }
}
