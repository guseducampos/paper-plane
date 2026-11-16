import SwiftUI

struct Editor: View {
    @Environment(\.dismiss) private var dismiss
    @State private var edits = 0

    var body: some View {
        VStack(spacing: 16) {
            Text("Edits \(edits)")
            Button("Edit") { edits += 1 }
            Button("Done") { dismiss() }
        }
        .onAppear { print("editor appear") }
        .onDisappear { print("editor disappear") }
    }
}

struct ContentView: View {
    @State private var showsEditor = false
    @State private var showsAlert = false
    @State private var showsDialog = false
    @State private var log = "nothing yet"

    var body: some View {
        VStack(spacing: 20) {
            Text(log)
            Button("Edit") { showsEditor = true }
            Button("Alert") { showsAlert = true }
            Button("Choose") { showsDialog = true }
        }
        .sheet(isPresented: $showsEditor, onDismiss: {
            print("sheet dismissed")
            log = "sheet closed"
        }) {
            Editor()
        }
        .alert("Delete the draft?", isPresented: $showsAlert) {
            Button("Delete", role: .destructive) {
                print("deleted")
                log = "deleted"
            }
            Button("Keep", role: .cancel) { print("kept") }
        } message: {
            Text("This cannot be undone.")
        }
        .confirmationDialog("Pick a color", isPresented: $showsDialog, titleVisibility: .visible) {
            Button("Red") { log = "red" }
            Button("Blue") { log = "blue" }
        }
    }
}
