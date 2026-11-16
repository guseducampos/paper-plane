import SwiftUI

struct Item: Hashable {
    let number: Int
}

struct Screen: View {
    let item: Item
    @Binding var path: [Item]
    @State private var visits = 0

    var body: some View {
        VStack(spacing: 6) {
            Text("Item \(item.number) at depth \(path.count), visits \(visits)")
            NavigationLink("Next", value: Item(number: item.number + 1))
            Button("Pop") {
                visits += 1
                path.removeLast()
            }
            Button("Root") { path = [] }
        }
        .onAppear { print("appear \(item.number)") }
    }
}

struct ContentView: View {
    @State private var path: [Item] = []

    var body: some View {
        NavigationStack(path: $path) {
            VStack(spacing: 6) {
                Text("Depth \(path.count)")
                Button("Push") { path.append(Item(number: 1)) }
            }
            .navigationDestination(for: Item.self) { item in
                Screen(item: item, path: $path)
            }
        }
        .onChange(of: path.count) { print("count \(path.count)") }
        .frame(width: 320, height: 200)
    }
}
