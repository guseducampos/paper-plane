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
    var todos = [Todo(id: 1, title: "Plan"), Todo(id: 2, title: "Build")]

    func add() {
        todos.append(Todo(id: todos.count + 1, title: "Item \(todos.count + 1)"))
    }
}

struct TodoRow: View {
    @Bindable var todo: Todo

    var body: some View {
        Toggle(todo.title, isOn: $todo.done)
    }
}

struct ContentView: View {
    @State private var list = TodoList()
    @State private var changes = 0

    var body: some View {
        VStack(alignment: .leading) {
            ForEach(list.todos) { todo in
                TodoRow(todo: todo)
            }
            Text("Done \(list.todos.filter(\.done).count) of \(list.todos.count), changes \(changes)")
            Button("Add") { list.add() }
        }
        .onChange(of: list.todos.count) { changes += 1 }
    }
}
