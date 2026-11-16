import SwiftUI

struct ContentView: View {
    @State private var chores = ["Dishes", "Laundry", "Trash"]
    @State private var archived = 0

    var body: some View {
        NavigationStack {
            List {
                ForEach(chores, id: \.self) { chore in
                    Text(chore)
                        .swipeActions(edge: .leading) {
                            Button("Archive") { archived += 1 }
                                .tint(.blue)
                        }
                }
                .onDelete { offsets in
                    chores.remove(atOffsets: offsets)
                    print("left", chores)
                }
                .onMove { source, destination in
                    chores.move(fromOffsets: source, toOffset: destination)
                }
                Text("Archived \(archived)")
            }
            .navigationTitle("Chores")
            .toolbar {
                EditButton()
            }
        }
    }
}
