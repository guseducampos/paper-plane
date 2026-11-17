import SwiftUI

struct Note: Identifiable {
    let id: Int
}

struct ContentView: View {
    @State private var note: Note?

    var body: some View {
        Text("Notes")
            .sheet(item: $note) { note in
                Text("Note \(note.id)")
            }
            .task {
                for id in 0..<200 where !Task.isCancelled {
                    note = Note(id: id)
                    try? await Task.sleep(for: .milliseconds(60))
                }
            }
    }
}
