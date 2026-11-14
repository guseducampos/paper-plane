import SwiftUI

struct Task: Identifiable {
    let id: Int
    var title: String
    var done: Bool
}

struct ContentView: View {
    @State private var tasks = [Task(id: 0, title: "Write", done: false)]
    @State private var nextID = 1

    var body: some View {
        VStack {
            Button("Add") {
                tasks.append(Task(id: nextID, title: "Task \(nextID)", done: false))
                nextID += 1
            }
            Button("Finish first") {
                if !tasks.isEmpty {
                    tasks[0].done = true
                }
            }
            Button("Remove last") {
                if !tasks.isEmpty {
                    tasks.removeLast()
                }
            }
            ForEach(tasks) { task in
                HStack {
                    Image(systemName: task.done ? "checkmark.circle" : "circle")
                    Text(task.title)
                }
            }
            Text("\(tasks.filter { $0.done }.count) of \(tasks.count) done")
        }
        .padding()
    }
}
