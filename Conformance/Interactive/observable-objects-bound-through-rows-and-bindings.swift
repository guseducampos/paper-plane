import SwiftUI

@Observable
final class Todo: Identifiable {
    let id: Int
    var title: String
    var done = false

    init(id: Int, title: String) {
        self.id = id
        self.title = title
    }
}

@Observable
final class TodoList {
    var todos = [Todo(id: 1, title: "Milk"), Todo(id: 2, title: "Bread")]
}

struct Row: View {
    @Binding var todo: Todo

    var body: some View {
        Toggle(todo.title, isOn: $todo.done)
    }
}

struct ContentView: View {
    @State private var list = TodoList()

    var body: some View {
        @Bindable var list = list
        VStack(alignment: .leading) {
            Row(todo: $list.todos[1])
            ForEach($list.todos) { $todo in
                Toggle("Row \(todo.id)", isOn: $todo.done)
            }
            Text("Done \(list.todos.filter { $0.done }.count) \(list.todos[0].title)")
        }
        .frame(width: 260)
    }
}
