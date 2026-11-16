import SwiftUI

final class Cache {
    var hits = 0
}

@Observable
final class Store {
    let cache = Cache()
    var name = "store"
}

struct Child: View {
    let store: Store

    var body: some View {
        Text("\(store.name) \(store.cache.hits)")
    }
}

struct ContentView: View {
    @State private var store = Store()

    var body: some View {
        Child(store: store)
    }
}
