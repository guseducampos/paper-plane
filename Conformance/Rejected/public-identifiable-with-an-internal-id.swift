import SwiftUI

public struct Item: Identifiable {
    let id: Int
}

struct ContentView: View {
    let items = [Item(id: 1)]

    var body: some View {
        ForEach(items) { item in
            Text("\(item.id)")
        }
    }
}
