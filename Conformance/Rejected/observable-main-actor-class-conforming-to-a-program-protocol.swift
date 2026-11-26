import SwiftUI

protocol Named {
    var name: String { get }
}

@Observable @MainActor final class Store: Named {
    var name = "a"
}

struct ContentView: View {
    @State private var store = Store()

    var body: some View {
        Text(store.name)
    }
}
