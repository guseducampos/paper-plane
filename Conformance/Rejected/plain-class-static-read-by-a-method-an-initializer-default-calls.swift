import SwiftUI

@MainActor final class Tally {
    static let shared = Tally()
    var total = 0

    static func current() -> Int {
        shared.total
    }
}

struct Badge: View {
    let total: Int

    init(total: Int = Tally.current()) {
        self.total = total
    }

    var body: some View {
        Text("Total \(total)")
    }
}

struct ContentView: View {
    var body: some View {
        Badge()
    }
}
