import SwiftUI

struct Item: Hashable {
    let number: Int
}

struct Detail: View {
    let item: Item

    var body: some View {
        Text("Detail \(item.number)")
            .onAppear { print("detail \(item.number)") }
    }
}

struct ContentView: View {
    @State private var path: [Item] = []

    var body: some View {
        NavigationStack(path: $path) {
            VStack(spacing: 6) {
                Text("Depth \(path.count)")
                Button("Push") { path.append(Item(number: path.count + 1)) }
            }
            .navigationDestination(for: Item.self) { Detail(item: $0) }
            .navigationDestination(for: Int.self) {
                Text("Number \($0)")
            }
        }
        .frame(width: 320, height: 200)
    }
}
