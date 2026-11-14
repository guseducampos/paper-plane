import SwiftUI

struct Item: Identifiable {
    private let id: Int
    init(id: Int) { self.id = id }
}

struct ContentView: View {
    let items = [Item(id: 1)]

    var body: some View {
        Text("a")
    }
}
