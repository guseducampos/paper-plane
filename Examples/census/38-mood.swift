import SwiftUI

enum Mood: Int, CaseIterable, Identifiable {
    case awful, bad, okay, good, great

    var id: Int { rawValue }

    var emoji: String {
        ["😣", "🙁", "😐", "🙂", "😄"][rawValue]
    }

    var color: Color {
        switch self {
        case .awful: .red
        case .bad: .orange
        case .okay: .yellow
        case .good: .mint
        case .great: .green
        }
    }
}

struct Entry: Identifiable {
    let id = UUID()
    let mood: Mood
    let note: String
    let date: Date
}

struct ContentView: View {
    @State private var entries: [Entry] = []
    @State private var mood: Mood = .okay
    @State private var note = ""

    var body: some View {
        VStack(spacing: 16) {
            Text("How are you feeling?").font(.title2)
            HStack {
                ForEach(Mood.allCases) { m in
                    Text(m.emoji)
                        .font(.largeTitle)
                        .padding(6)
                        .background(mood == m ? m.color.opacity(0.4) : .clear, in: Circle())
                        .onTapGesture { mood = m }
                }
            }
            TextField("Add a note", text: $note, axis: .vertical)
                .lineLimit(3...5)
                .textFieldStyle(.roundedBorder)
            Button("Save entry") {
                entries.insert(Entry(mood: mood, note: note, date: .now), at: 0)
                note = ""
            }
            .buttonStyle(.borderedProminent)
            List(entries) { entry in
                HStack {
                    Text(entry.mood.emoji).font(.title)
                    VStack(alignment: .leading) {
                        Text(entry.note.isEmpty ? "No note" : entry.note)
                        Text(entry.date, format: .dateTime.hour().minute())
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .listRowBackground(entry.mood.color.opacity(0.15))
            }
        }
        .padding()
    }
}
