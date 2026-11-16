import SwiftUI

@MainActor final class Tally {
    var total = 0
}

let tally = Tally()

@MainActor @Observable final class Store {
    var bump: () -> Void
    var read: () -> Int

    init() {
        bump = { tally.total += 1 }
        read = { tally.total }
    }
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
