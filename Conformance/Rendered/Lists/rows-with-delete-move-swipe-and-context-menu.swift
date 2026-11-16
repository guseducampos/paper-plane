import SwiftUI

struct Fruit: Identifiable {
    let id: Int
    let name: String
}

struct ContentView: View {
    @State private var fruits = [Fruit(id: 1, name: "Apple"), Fruit(id: 2, name: "Pear"), Fruit(id: 3, name: "Plum")]
    @State private var tasks = ["Wash", "Cook", "Read"]
    @State private var selected: Int? = 2

    var body: some View {
        HStack(alignment: .top) {
            List(selection: $selected) {
                ForEach(fruits) { fruit in
                    Text(fruit.name)
                        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                            Button(role: .destructive) {
                                fruits.removeAll { $0.id == fruit.id }
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                        .contextMenu {
                            Button("Rename") { }
                            Button("Remove", role: .destructive) { }
                        }
                }
                .onDelete { offsets in
                    fruits.remove(atOffsets: offsets)
                }
                .onMove { source, destination in
                    fruits.move(fromOffsets: source, toOffset: destination)
                }
            }
            .frame(width: 150, height: 140)
            List {
                ForEach(tasks, id: \.self) { task in
                    Label(task, systemImage: "checkmark.circle")
                }
                .onDelete(perform: delete)
            }
            .frame(width: 150, height: 140)
            VStack {
                Button(role: .destructive) { } label: {
                    Label("Delete all", systemImage: "trash")
                }
                Button("Cancel", role: .cancel) { }
                Button("Remove", role: .destructive) { }
            }
        }
        .padding()
    }

    func delete(at offsets: IndexSet) {
        tasks.remove(atOffsets: offsets)
    }
}
