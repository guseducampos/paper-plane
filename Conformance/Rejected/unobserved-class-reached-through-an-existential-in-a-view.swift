import SwiftUI

protocol Store {
    var items: [String] { get }
}

final class PlainStore: Store {
    var items = ["a"]
}

struct ContentView: View {
    let store: any Store = PlainStore()

    var body: some View {
        Text(store.items[0])
    }
}
