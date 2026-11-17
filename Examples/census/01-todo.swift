import SwiftUI

struct TodoItem: Identifiable {
    let id = UUID()
    var title: String
    var isDone: Bool = false
}

struct ContentView: View {
    @State private var items: [TodoItem] = [
        TodoItem(title: "Buy milk"),
        TodoItem(title: "Walk the dog", isDone: true),
        TodoItem(title: "Write report")
    ]
    @State private var newTitle = ""

    var remaining: Int {
        items.filter { !$0.isDone }.count
    }

    var body: some View {
        NavigationStack {
            VStack {
                HStack {
                    TextField("New task", text: $newTitle)
                        .textFieldStyle(.roundedBorder)
                    Button("Add") {
                        guard !newTitle.isEmpty else { return }
                        items.append(TodoItem(title: newTitle))
                        newTitle = ""
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding()
                List {
                    ForEach($items) { $item in
                        HStack {
                            Image(systemName: item.isDone ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(item.isDone ? .green : .secondary)
                                .onTapGesture { item.isDone.toggle() }
                            Text(item.title)
                                .strikethrough(item.isDone)
                        }
                    }
                    .onDelete { offsets in
                        items.remove(atOffsets: offsets)
                    }
                }
                Text("\(remaining) remaining")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .navigationTitle("Todo")
        }
    }
}
