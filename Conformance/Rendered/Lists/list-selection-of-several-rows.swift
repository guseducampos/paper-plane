import SwiftUI

struct Note: Identifiable {
    let id: Int
    let title: String
}

enum Folder: String, CaseIterable, Identifiable {
    case inbox, archive, trash

    var id: Self { self }
}

struct ContentView: View {
    @State private var selectedNotes: Set<Note.ID> = [1, 3]
    @State private var folders = Set<Folder>([.inbox, .trash])
    @State private var names: Set<String> = ["Two"]
    @State private var nothing = Set<Int>()
    let notes = [Note(id: 1, title: "Ideas"), Note(id: 2, title: "Groceries"), Note(id: 3, title: "Trips")]

    var body: some View {
        HStack(alignment: .top) {
            List(notes, selection: $selectedNotes) { note in
                Text(note.title)
            }
            .frame(width: 120, height: 140)
            List(selection: $folders) {
                ForEach(Folder.allCases) { folder in
                    Label(folder.rawValue, systemImage: "folder")
                }
            }
            .listStyle(.sidebar)
            .frame(width: 120, height: 140)
            List(selection: $names) {
                Text("One").tag("One")
                Text("Two").tag("Two")
                Text("Untagged")
            }
            .frame(width: 120, height: 140)
            List(selection: $nothing) {
                Text("A").tag(1)
                Text("B").tag(2)
            }
            .frame(width: 120, height: 140)
        }
        .padding()
    }
}
