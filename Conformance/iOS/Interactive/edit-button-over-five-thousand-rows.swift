import SwiftUI

struct Chore: Identifiable {
    let id: Int
}

struct ContentView: View {
    @State private var chores = (0..<5000).map { Chore(id: $0) }

    var body: some View {
        NavigationStack {
            List {
                ForEach(chores) { chore in
                    Text("Chore \(chore.id)")
                }
                .onDelete { offsets in
                    chores.remove(atOffsets: offsets)
                    print("left", chores.count)
                }
                .onMove { source, destination in
                    chores.move(fromOffsets: source, toOffset: destination)
                }
            }
            .navigationTitle("Chores")
            .toolbar {
                EditButton()
            }
        }
    }
}
