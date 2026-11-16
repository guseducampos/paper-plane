import SwiftUI

struct Photo: Identifiable {
    let id: Int
    let name: String
}

struct ContentView: View {
    @State private var showsSheet = false
    @State private var asks = false
    @State private var chooses = false
    @State private var peeks = false
    @State private var photo: Photo? = nil

    var body: some View {
        VStack(spacing: 12) {
            Text("Library")
                .font(.title)
            Button("Add photo") { showsSheet = true }
                .sheet(isPresented: $showsSheet) {
                    Text("New photo")
                }
            Button("Delete all") { asks = true }
                .alert("Delete all photos?", isPresented: $asks) {
                    Button("Delete", role: .destructive) { }
                    Button("Cancel", role: .cancel) { }
                } message: {
                    Text("This cannot be undone.")
                }
            Text("Options")
                .confirmationDialog("Options", isPresented: $chooses, titleVisibility: .visible) {
                    Button("Share") { }
                }
                .popover(isPresented: $peeks) {
                    Text("Details")
                }
        }
        .padding()
        .sheet(item: $photo) { photo in
            Text(photo.name)
        }
    }
}
