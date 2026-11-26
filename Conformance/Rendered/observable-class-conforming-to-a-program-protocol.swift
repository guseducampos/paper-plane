import SwiftUI

protocol Named {
    var name: String { get }
}

@Observable final class Store: Named {
    var name = "store"
}

struct ContentView: View {
    @State private var store = Store()

    var body: some View {
        Text(store.name).padding()
    }
}
