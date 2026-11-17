import SwiftUI

struct Fruit: Identifiable, Hashable {
    let id: Int
    let name: String
}

struct ContentView: View {
    @State private var selection: Fruit?
    private let fruits = [Fruit(id: 1, name: "Apple"), Fruit(id: 2, name: "Pear")]

    var body: some View {
        NavigationSplitView {
            List(fruits, selection: $selection) { fruit in
                NavigationLink(fruit.name, value: fruit)
            }
            .navigationTitle("Fruits")
        } detail: {
            if let selection {
                Text("Picked \(selection.name)")
                    .navigationTitle(selection.name)
            } else {
                Text("Pick a fruit")
            }
        }
        .onChange(of: selection) { _, newValue in print("selection", newValue?.name ?? "none") }
    }
}
