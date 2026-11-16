import SwiftUI

@MainActor final class Tally {
    static let shared = Tally()
    var total = 0
}

@MainActor @Observable final class Store {
    var bump: () -> Void = { Tally.shared.total += 1 }
    var read: () -> Int = { Tally.shared.total }
}

struct ContentView: View {
    @State private var store = Store()

    var body: some View {
        VStack {
            Text("Total \(store.read())")
            Button("Bump") { store.bump() }
        }
    }
}
