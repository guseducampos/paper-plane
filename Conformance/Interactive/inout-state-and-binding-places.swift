import SwiftUI

struct Tripler: View {
    @Binding var value: Int

    var body: some View {
        Button("Triple") {
            triple(&value)
        }
    }

    func triple(_ number: inout Int) {
        number *= 3
    }
}

struct Entry {
    var title: String
    var score = 0
}

struct ContentView: View {
    @State private var count = 0
    @State private var log: [String] = []
    @State private var entries = [Entry(title: "a"), Entry(title: "b")]

    var body: some View {
        VStack {
            Text("count \(count)")
            Text(log.joined(separator: ", "))
            Text(entries.map { "\($0.title) \($0.score)" }.joined(separator: ", "))
            Button("Bump") {
                bump(&count)
            }
            Button("Score") {
                addScore(&entries[1].score)
                addScore(&entries[1].score)
            }
            Tripler(value: $count)
        }
        .padding()
    }

    func bump(_ value: inout Int) {
        value += 1
        log.append("saw \(count) set \(value)")
    }

    func addScore(_ score: inout Int) {
        score += 5
        print("score", score, entries[1].score)
    }
}
