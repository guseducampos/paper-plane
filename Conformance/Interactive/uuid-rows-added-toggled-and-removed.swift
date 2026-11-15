import SwiftUI

struct Task: Identifiable {
    var id = UUID()
    var title: String
    var done = false
}

struct ContentView: View {
    @State private var tasks = [Task(title: "Write"), Task(title: "Read")]
    @State private var added = 0

    var body: some View {
        VStack {
            Button("Add") {
                added += 1
                tasks.append(Task(title: "Task \(added)"))
            }
            Button("Remove last") {
                if !tasks.isEmpty {
                    tasks.removeLast()
                }
            }
            Text("\(tasks.filter { $0.done }.count) of \(tasks.count) done")
            ForEach($tasks) { $task in
                HStack {
                    Toggle(task.title, isOn: $task.done)
                    Button("Rename") {
                        if let index = tasks.firstIndex(where: { $0.id == task.id }) {
                            tasks[index].title += "!"
                        }
                    }
                }
            }
        }
        .frame(width: 320)
    }
}
