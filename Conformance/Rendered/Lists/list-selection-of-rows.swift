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
    @State private var selectedNote: Int? = 2
    @State private var folder: Folder? = .archive
    @State private var none: Int? = nil
    let notes = [Note(id: 1, title: "Ideas"), Note(id: 2, title: "Groceries"), Note(id: 3, title: "Trips")]

    var body: some View {
        HStack(alignment: .top) {
            List(notes, selection: $selectedNote) { note in
                Text(note.title)
            }
            .frame(width: 140, height: 140)
            List(selection: $folder) {
                ForEach(Folder.allCases) { folder in
                    Label(folder.rawValue, systemImage: "folder")
                }
            }
            .listStyle(.sidebar)
            .frame(width: 140, height: 140)
            List(selection: $none) {
                Text("One").tag(1)
                Text("Two").tag(2)
                Text("Untagged")
            }
            .frame(width: 140, height: 140)
        }
        .padding()
    }
}
