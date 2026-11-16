import SwiftUI

@Observable
final class Store {
    var count = 0
}

struct ContentView: View {
    @StateObject private var store = Store()

    var body: some View {
        Text("\(store.count)")
    }
}
