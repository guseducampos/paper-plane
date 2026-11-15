import SwiftUI

struct Task: Identifiable {
    let id: Int
    var title: String
    var done: Bool
}

struct Tag {
    var name: String
    var pinned: Bool
}

struct Badge: View {
    @Binding var task: Task
    @State private var taps = 0

    var body: some View {
        Button("\(task.title) \(taps)") {
            taps += 1
            task.title += "!"
        }
    }
}

struct ContentView: View {
    @State private var tasks = [Task(id: 0, title: "Write", done: false), Task(id: 1, title: "Read", done: true)]
    @State private var tags = [Tag(name: "home", pinned: false), Tag(name: "work", pinned: true)]
    @State private var nextID = 2

    var body: some View {
        VStack {
            ForEach($tags, id: \.name) { $tag in
                Toggle(tag.name, isOn: $tag.pinned)
            }
            Button("Add") {
                tasks.append(Task(id: nextID, title: "Task \(nextID)", done: false))
                nextID += 1
            }
            Button("Drop first") {
                tasks.removeFirst()
            }
            Text("\(tasks.filter { $0.done }.count) done, \(tags.filter { $0.pinned }.count) pinned")
            ForEach($tasks) { $task in
                HStack {
                    Toggle(task.title, isOn: $task.done)
                    Badge(task: $task)
                }
            }
        }
        .frame(width: 320)
    }
}
