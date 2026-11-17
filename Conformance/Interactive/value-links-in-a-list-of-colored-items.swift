import SwiftUI

struct Item: Identifiable, Hashable {
    let id: Int
    let name: String
    let color: Color
}

struct ContentView: View {
    let items = [Item(id: 1, name: "One", color: .red), Item(id: 2, name: "Two", color: .blue), Item(id: 3, name: "Three", color: .red)]

    var body: some View {
        NavigationStack {
            List(items) { item in
                NavigationLink(value: item) {
                    Text(item.name)
                }
            }
            .navigationDestination(for: Item.self) { item in
                Text("Detail \(item.name)")
            }
        }
        .frame(width: 300, height: 200)
    }
}
