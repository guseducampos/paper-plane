import SwiftUI

struct Item: Identifiable {
    let name: Int
    init(id: Int) { name = id }
}

struct ContentView: View {
    let items = [Item(id: 1)]

    var body: some View {
        Text("a")
    }
}
