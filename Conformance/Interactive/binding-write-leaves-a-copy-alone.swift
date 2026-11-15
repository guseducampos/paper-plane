import SwiftUI

struct Task {
    var title: String
    var done: Bool
}

struct Group {
    var name: String
    var tasks: [Task]
}

struct ContentView: View {
    @State private var groups = [Group(name: "Home", tasks: [Task(title: "Sweep", done: false), Task(title: "Cook", done: false)])]
    @State private var saved: [Group] = []

    var body: some View {
        VStack {
            Button("Save") { saved = groups }
            Toggle("Sweep", isOn: $groups[0].tasks[0].done)
            Toggle("Sweep again", isOn: $groups[0].tasks[0].done)
            TextField("Cook", text: $groups[0].tasks[1].title)
            Text("now \(groups[0].tasks[0].done ? "done" : "open") \(groups[0].tasks[1].title)")
            Text("saved \(saved.count) \(saved.first?.tasks[0].done == true ? "done" : "open") \(saved.first?.tasks[1].title ?? "-")")
        }
        .frame(width: 300)
    }
}
