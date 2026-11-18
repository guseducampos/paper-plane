import SwiftUI

struct Task2: Identifiable {
    let id: Int
    let title: String
}

struct Toggler: View {
    let title: String
    @State private var done = false

    var body: some View {
        Button(done ? "\(title) done" : title) { done.toggle() }
    }
}

struct ContentView: View {
    @State private var tasks = [Task2(id: 1, title: "Write"), Task2(id: 2, title: "Test"), Task2(id: 3, title: "Ship")]

    var body: some View {
        VStack {
            Button("Swap") { tasks.swapAt(0, 2) }
            rows(tasks) { task in
                Toggler(title: task.title)
            }
        }
        .frame(width: 200)
    }

    func rows<Item: Identifiable, Row: View>(_ items: [Item], @ViewBuilder row: @escaping (Item) -> Row) -> some View {
        VStack {
            ForEach(items) { item in
                row(item)
            }
        }
    }
}
