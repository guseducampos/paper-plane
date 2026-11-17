import SwiftUI

struct Item: Identifiable, Hashable {
    let id: Int
    let name: String
}

struct ContentView: View {
    let items = [Item(id: 1, name: "One"), Item(id: 2, name: "Two"), Item(id: 3, name: "Three")]
    @State private var tab = 1

    var body: some View {
        TabView(selection: $tab) {
            Text("First")
                .tabItem { Label("First", systemImage: "star") }
                .tag(0)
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
            .tabItem { Label("Second", systemImage: "list.bullet") }
            .tag(1)
        }
        .frame(width: 300, height: 240)
    }
}
