import SwiftUI

struct Chore: Identifiable {
    let id: Int
    var title: String
    var done: Bool
}

struct ContentView: View {
    @State private var tasks = (0..<200).map { Chore(id: $0, title: "Task \($0)", done: $0 % 3 == 0) }
    @State private var nextID = 200

    var body: some View {
        VStack(alignment: .leading) {
            Button("Add task") {
                tasks.insert(Chore(id: nextID, title: "Task \(nextID)", done: false), at: 0)
                nextID += 1
            }
            List {
                ForEach($tasks) { $task in
                    Toggle(task.title, isOn: $task.done)
                }
                .onDelete { offsets in
                    tasks.remove(atOffsets: offsets)
                }
                .onMove { source, destination in
                    tasks.move(fromOffsets: source, toOffset: destination)
                }
            }
        }
        .padding()
        .frame(width: 360, height: 600)
    }
}
