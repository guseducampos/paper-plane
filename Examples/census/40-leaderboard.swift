import SwiftUI

struct Player: Identifiable {
    let id = UUID()
    let name: String
    var score: Int
}

struct ContentView: View {
    @State private var players = [
        Player(name: "Ava", score: 1520),
        Player(name: "Liam", score: 1340),
        Player(name: "Noah", score: 1710),
        Player(name: "Mia", score: 980),
        Player(name: "Zoe", score: 1215)
    ]

    var ranked: [Player] {
        players.sorted { $0.score > $1.score }
    }

    func medal(for rank: Int) -> String? {
        switch rank {
        case 0: return "🥇"
        case 1: return "🥈"
        case 2: return "🥉"
        default: return nil
        }
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(Array(ranked.enumerated()), id: \.element.id) { rank, player in
                    HStack {
                        if let medal = medal(for: rank) {
                            Text(medal).font(.title2)
                        } else {
                            Text("\(rank + 1)")
                                .frame(width: 30)
                                .foregroundStyle(.secondary)
                        }
                        Text(player.name)
                        Spacer()
                        Text("\(player.score)")
                            .monospacedDigit()
                            .fontWeight(rank == 0 ? .bold : .regular)
                    }
                }
            }
            .animation(.default, value: ranked.map(\.id))
            .navigationTitle("Leaderboard")
            .toolbar {
                Button("Simulate") {
                    let index = Int.random(in: 0..<players.count)
                    players[index].score += Int.random(in: 50...300)
                }
            }
        }
    }
}
