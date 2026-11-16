import SwiftUI

@MainActor final class Tally {
    var total = 0
}

let tally = Tally()

@MainActor @Observable final class Store {
    var label = "Total"
    var total: Int { tally.total }
    func bump() { tally.total += 1 }
}

struct ContentView: View {
    @State private var store = Store()

    var body: some View {
        VStack {
            Text("\(store.label) \(store.total)")
            Button("Bump") { store.bump() }
        }
    }
}
