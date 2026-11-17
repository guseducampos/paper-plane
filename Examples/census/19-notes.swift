import SwiftUI

struct Note: Identifiable, Hashable {
    let id = UUID()
    var title: String
    var body: String
    var date = Date()
}

struct ContentView: View {
    @State private var notes = [
        Note(title: "Ideas", body: "Build a prototype app"),
        Note(title: "Groceries", body: "Eggs, bread, coffee")
    ]
    @State private var selection: Note.ID?
    @State private var query = ""

    var filtered: [Note] {
        query.isEmpty ? notes : notes.filter { $0.title.localizedCaseInsensitiveContains(query) }
    }

    var body: some View {
        NavigationSplitView {
            List(filtered, selection: $selection) { note in
                VStack(alignment: .leading) {
                    Text(note.title).font(.headline)
                    Text(note.date, style: .date).font(.caption).foregroundStyle(.secondary)
                }
            }
            .searchable(text: $query)
            .navigationTitle("Notes")
            .toolbar {
                Button {
                    let note = Note(title: "Untitled", body: "")
                    notes.append(note)
                    selection = note.id
                } label: {
                    Label("New", systemImage: "square.and.pencil")
                }
            }
        } detail: {
            if let index = notes.firstIndex(where: { $0.id == selection }) {
                VStack {
                    TextField("Title", text: $notes[index].title)
                        .font(.title)
                    TextEditor(text: $notes[index].body)
                }
                .padding()
            } else {
                ContentUnavailableView("No note selected", systemImage: "note.text")
            }
        }
    }
}
