import SwiftUI

struct Item: Identifiable {
    let id = UUID()
    let name: String
}

struct ContentView: View {
    @State private var items = [Item(name: "Photos"), Item(name: "Documents"), Item(name: "Music")]
    @State private var itemToDelete: Item?
    @State private var showClearAlert = false
    @State private var showDialog = false
    @State private var message = "Nothing happened yet"

    var body: some View {
        VStack(spacing: 16) {
            List(items) { item in
                HStack {
                    Text(item.name)
                    Spacer()
                    Button("Delete", role: .destructive) {
                        itemToDelete = item
                    }
                }
            }
            Text(message).foregroundStyle(.secondary)
            Button("Clear all") { showClearAlert = true }
            Button("More...") { showDialog = true }
        }
        .padding()
        .alert("Delete \(itemToDelete?.name ?? "")?", isPresented: Binding(
            get: { itemToDelete != nil },
            set: { if !$0 { itemToDelete = nil } }
        )) {
            Button("Delete", role: .destructive) {
                items.removeAll { $0.id == itemToDelete?.id }
                message = "Deleted"
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This cannot be undone.")
        }
        .alert("Clear everything?", isPresented: $showClearAlert) {
            Button("Clear", role: .destructive) { items = [] }
            Button("Cancel", role: .cancel) {}
        }
        .confirmationDialog("Options", isPresented: $showDialog) {
            Button("Export") { message = "Exported" }
            Button("Share") { message = "Shared" }
        }
    }
}
