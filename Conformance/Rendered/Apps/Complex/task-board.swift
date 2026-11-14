import SwiftUI

enum Status: Int, CaseIterable, Identifiable {
    case todo
    case doing
    case done

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .todo: return "To Do"
        case .doing: return "Doing"
        case .done: return "Done"
        }
    }

    var tint: Color {
        switch self {
        case .todo: return .gray
        case .doing: return .blue
        case .done: return .green
        }
    }
}

enum Priority: Int {
    case low = 1
    case medium = 2
    case high = 3
}

struct Card: Identifiable {
    let id: Int
    let title: String
    let status: Status
    let priority: Priority
    let points: Int
}

struct CardView: View {
    let card: Card

    var flag: Color {
        switch card.priority {
        case .low: return .secondary
        case .medium: return .orange
        case .high: return .red
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(card.title)
                .font(.subheadline.weight(.medium))
                .lineLimit(2)
            HStack {
                Image(systemName: "flag.fill")
                    .foregroundStyle(flag)
                Spacer()
                Text("\(card.points) pt")
                    .font(.caption2)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background { Capsule().fill(Color.gray.opacity(0.15)) }
            }
            .font(.caption)
        }
        .padding(8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 6))
        .shadow(color: .black.opacity(0.1), radius: 2, y: 1)
    }
}

struct Column: View {
    let status: Status
    let cards: [Card]

    var points: Int { cards.reduce(0) { $0 + $1.points } }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Circle().fill(status.tint).frame(width: 8, height: 8)
                Text(status.title).font(.headline)
                Spacer()
                Text("\(points)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            ForEach(cards) { card in
                CardView(card: card)
            }
            Spacer(minLength: 0)
        }
        .padding(8)
        .frame(width: 150)
        .background(status.tint.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }
}

struct ContentView: View {
    let cards = [
        Card(id: 1, title: "Design login", status: .done, priority: .high, points: 3),
        Card(id: 2, title: "Write API client", status: .doing, priority: .high, points: 5),
        Card(id: 3, title: "Settings screen", status: .todo, priority: .medium, points: 2),
        Card(id: 4, title: "Onboarding copy", status: .todo, priority: .low, points: 1),
        Card(id: 5, title: "Charts", status: .doing, priority: .medium, points: 3),
        Card(id: 6, title: "Fix crash", status: .todo, priority: .high, points: 2),
    ]

    func cards(in status: Status) -> [Card] {
        cards
            .filter { $0.status == status }
            .sorted { $0.priority.rawValue > $1.priority.rawValue }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Sprint Board").font(.title2.bold())
            HStack(alignment: .top, spacing: 10) {
                ForEach(Status.allCases) { status in
                    Column(status: status, cards: cards(in: status))
                }
            }
        }
        .padding()
        .frame(height: 380)
    }
}
