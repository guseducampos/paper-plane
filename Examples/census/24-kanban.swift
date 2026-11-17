import SwiftUI

enum Status: String, CaseIterable {
    case todo = "To Do"
    case doing = "Doing"
    case done = "Done"

    var next: Status? {
        switch self {
        case .todo: return .doing
        case .doing: return .done
        case .done: return nil
        }
    }
}

struct Card: Identifiable {
    let id = UUID()
    var title: String
    var status: Status
}

struct Column: View {
    let status: Status
    let cards: [Card]
    let advance: (Card) -> Void

    var body: some View {
        VStack(alignment: .leading) {
            Text(status.rawValue).font(.headline)
            ForEach(cards) { card in
                HStack {
                    Text(card.title)
                    Spacer()
                    if card.status.next != nil {
                        Button { advance(card) } label: {
                            Image(systemName: "chevron.right")
                        }
                    }
                }
                .padding()
                .background(.background)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .shadow(radius: 1)
            }
            Spacer()
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .background(Color.gray.opacity(0.15))
    }
}

struct ContentView: View {
    @State private var cards = [
        Card(title: "Design logo", status: .todo),
        Card(title: "Write copy", status: .doing),
        Card(title: "Ship v1", status: .done),
        Card(title: "Set up CI", status: .todo)
    ]

    var body: some View {
        HStack(spacing: 12) {
            ForEach(Status.allCases, id: \.self) { status in
                Column(status: status, cards: cards.filter { $0.status == status }) { card in
                    if let i = cards.firstIndex(where: { $0.id == card.id }), let next = card.status.next {
                        cards[i].status = next
                    }
                }
            }
        }
        .padding()
    }
}
