import SwiftUI

struct Note: Identifiable {
    let id: Int
    let title: String
}

struct Cover: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 16) {
            Text("Full screen")
            Button("Close cover") { dismiss() }
        }
        .onDisappear { print("cover gone") }
    }
}

struct ContentView: View {
    @State private var selected: Note?
    @State private var showsCover = false
    private let notes = [Note(id: 1, title: "First"), Note(id: 2, title: "Second")]

    var body: some View {
        VStack(spacing: 16) {
            ForEach(notes) { note in
                Button("Open \(note.title)") { selected = note }
            }
            Button("Cover") { showsCover = true }
        }
        .sheet(item: $selected, onDismiss: { print("note closed") }) { note in
            VStack(spacing: 12) {
                Text("Note \(note.title)")
                Button("Next") { selected = Note(id: note.id + 10, title: "Later") }
                Button("Close") { selected = nil }
            }
            .presentationDragIndicator(.visible)
            .interactiveDismissDisabled()
        }
        .fullScreenCover(isPresented: $showsCover, onDismiss: { print("cover closed") }) {
            Cover()
        }
    }
}
