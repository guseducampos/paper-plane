import SwiftUI

struct Country: Identifiable {
    let name: String
    let region: String
    var id: String { name }
}

struct Score: Identifiable {
    let index: Int
    let points: Int
    var id: Int { index }
}

struct Note: Identifiable {
    let key: UUID
    let text: String
    var id: UUID { key }
}

enum Tab: String, CaseIterable, Identifiable {
    case home, search, settings
    var id: Self { self }
}

struct Player: Identifiable {
    let id: Int
    let name: String
}

struct ContentView: View {
    let countries = [Country(name: "Chile", region: "South"), Country(name: "Peru", region: "South")]
    let scores = [Score(index: 2, points: 30), Score(index: 1, points: 12)]
    let notes = [Note(key: UUID(uuidString: "00000000-0000-4000-8000-000000000001")!, text: "Milk")]
    let players = [Player(id: 7, name: "Ada"), Player(id: 3, name: "Lin")]
    let laps = [61.5, 59.25]

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            ForEach(countries) { country in
                Text("\(country.name), \(country.region)")
            }
            ForEach(scores) { score in
                Text("#\(score.index): \(score.points)")
            }
            ForEach(notes) { note in
                Label(note.text, systemImage: "cart")
            }
            HStack {
                ForEach(Tab.allCases) { tab in
                    Text(tab.rawValue)
                        .padding(4)
                        .background(Color.mint)
                }
            }
            ForEach(Tab.allCases, id: \.id) { tab in
                Text(tab.rawValue.uppercased())
            }
            ForEach(Array(players.enumerated()), id: \.element.id) { rank, player in
                Text("\(rank + 1). \(player.name)")
            }
            ForEach(Array(laps.enumerated()), id: \.offset) { index, lap in
                Text("Lap \(index + 1): \(lap)")
            }
            ForEach(countries, id: \.name.count) { country in
                Text(country.name)
            }
        }
        .padding()
        .frame(width: 300)
    }
}
