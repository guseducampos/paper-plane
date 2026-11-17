import SwiftUI

struct ContentView: View {
    @State private var showsNotes = false
    @State private var showsSizes = false
    @State private var saves = 0

    var body: some View {
        VStack(spacing: 20) {
            Text("Saves \(saves)")
            Button("Notes") { showsNotes = true }
            Button("Sizes") { showsSizes = true }
        }
        .sheet(isPresented: $showsNotes) {
            VStack(spacing: 16) {
                Text("Half height")
                Button("Save") {
                    saves += 1
                    showsNotes = false
                }
            }
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showsSizes) {
            Text("Large only")
                .presentationDetents([.large])
        }
    }
}
