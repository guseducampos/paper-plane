import SwiftUI

private struct Item: Identifiable {
    private let id: Int
    let name: String

    init(id: Int, name: String) {
        self.id = id
        self.name = name
    }
}

struct ContentView: View {
    fileprivate let items = [Item(id: 1, name: "One")]

    var body: some View {
        ForEach(items) { item in
            Text(item.name)
        }
    }
}
