import SwiftUI

@Observable
final class Store {
    var count = 0
    var names: [String] = ["a"]

    func add() {
        count += 1
        names.append("n\(count)")
    }
}

struct Row: View {
    let store: Store

    var body: some View {
        Text("Rows \(store.names.count)")
    }
}

struct ContentView: View {
    @State private var store = Store()

    var body: some View {
        VStack {
            Text("Count \(store.count)")
            Row(store: store)
            Button("Add") { store.add() }
        }
    }
}
