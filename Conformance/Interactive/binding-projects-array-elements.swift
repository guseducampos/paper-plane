import SwiftUI

struct Task {
    var title: String
    var done: Bool
}

struct ContentView: View {
    @State private var tasks = [Task(title: "Write", done: false), Task(title: "Read", done: true)]
    @State private var names = ["Ada", "Grace"]

    var body: some View {
        VStack {
            ForEach(names.indices, id: \.self) { index in
                TextField("Name", text: $names[index])
            }
            Button("Add") {
                tasks.append(Task(title: "Task \(tasks.count)", done: false))
            }
            Text("\(tasks.filter { $0.done }.count) done: \(names.joined(separator: ","))")
            ForEach(tasks.indices, id: \.self) { index in
                Toggle(tasks[index].title, isOn: $tasks[index].done)
            }
        }
        .frame(width: 260)
    }
}
