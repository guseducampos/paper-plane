import SwiftUI

@MainActor final class Tally {
    static let shared = Tally()
    var total = 0
}

@MainActor final class Counter {
    let read: () -> Int
    let bump: () -> Void

    init(read: @escaping () -> Int = { Tally.shared.total }, bump: @escaping () -> Void = { Tally.shared.total += 1 }) {
        self.read = read
        self.bump = bump
    }
}

let counter = Counter()

struct ContentView: View {
    var body: some View {
        VStack {
            Text("Total \(counter.read())")
            Button("Bump") { counter.bump() }
        }
    }
}
