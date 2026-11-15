import SwiftUI

struct Note: Identifiable {
    let id = UUID()
    var title: String
}

struct Lap: Identifiable {
    let number: Int
    var id: Int { number }
}

struct LapRow: View {
    let lap: Lap
    @State private var marked = false

    var body: some View {
        Button("Lap \(lap.number) \(marked)") { marked.toggle() }
    }
}

struct ContentView: View {
    @State private var notes = [Note(title: "Milk"), Note(title: "Eggs")]
    @State private var selection: Note.ID?
    @State private var laps = [Lap(number: 1), Lap(number: 2)]

    var body: some View {
        VStack {
            Button("Rotate laps") { laps = [laps[1], laps[0]] }
            ForEach(notes) { note in
                Button(note.title) { selection = note.id }
            }
            if let selection, let note = notes.first(where: { $0.id == selection }) {
                Text("Selected \(note.title)")
            }
            ForEach(laps) { lap in
                LapRow(lap: lap)
            }
        }
        .padding()
    }
}
