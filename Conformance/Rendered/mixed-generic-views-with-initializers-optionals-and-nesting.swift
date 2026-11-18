import SwiftUI

struct Team: Identifiable {
    let id: String
    let members: [Member]
}

struct Member: Identifiable {
    let id: Int
    let name: String
}

struct Section2<Item: Identifiable, Header: View, Row: View>: View {
    let items: [Item]
    let header: Header
    let row: (Item) -> Row

    init(_ items: [Item], @ViewBuilder header: () -> Header, @ViewBuilder row: @escaping (Item) -> Row) {
        self.items = items
        self.header = header()
        self.row = row
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            header.bold()
            ForEach(items) { item in
                row(item).padding(.leading, 8)
            }
        }
    }
}

struct Labeled<Key: Hashable, Value, Content: View>: View {
    let keys: [Key]
    let fallback: Value?
    @ViewBuilder let content: (Key, Value?) -> Content

    var body: some View {
        HStack {
            ForEach(keys, id: \.self) { key in
                content(key, fallback)
            }
        }
    }
}

struct ContentView: View {
    let teams = [
        Team(id: "Red", members: [Member(id: 1, name: "Ada"), Member(id: 2, name: "Lin")]),
        Team(id: "Blue", members: [Member(id: 3, name: "Bo")]),
    ]
    let missingName: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Section2(teams) {
                Text("Teams")
            } row: { team in
                Section2(team.members) {
                    Text(team.id)
                } row: { member in
                    Text("\(member.id). \(member.name)")
                }
            }
            Labeled(keys: ["a", "b"], fallback: 3.5) { key, value in
                Text("\(key)=\(value ?? 0, specifier: "%.1f")")
            }
            Labeled(keys: [1, 2, 3], fallback: missingName) { key, value in
                Text("\(key):\(value ?? "none")")
            }
        }
        .frame(width: 260)
    }
}
