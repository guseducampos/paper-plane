import SwiftUI

struct Item {
    let id: Int
}

struct ContentView: View {
    let items = [Item(id: 1)]

    var body: some View {
        ForEach(items) { item in Text("\(item.id)") }
    }
}
