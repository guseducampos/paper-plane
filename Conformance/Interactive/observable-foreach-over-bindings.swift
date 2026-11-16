import SwiftUI

struct Chore: Identifiable {
    let id: Int
    var title: String
    var done = false
}

@Observable
final class Checklist {
    var tasks = [Chore(id: 1, title: "Wash"), Chore(id: 2, title: "Dry"), Chore(id: 3, title: "Fold")]

    var remaining: Int {
        tasks.filter { !$0.done }.count
    }
}

struct ContentView: View {
    @State private var checklist = Checklist()

    var body: some View {
        @Bindable var checklist = checklist
        VStack(alignment: .leading) {
            Toggle("First", isOn: $checklist.tasks[0].done)
            ForEach($checklist.tasks) { $task in
                Toggle(task.title, isOn: $task.done)
            }
            Text("Remaining \(checklist.remaining)")
        }
    }
}
