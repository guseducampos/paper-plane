import SwiftUI

@MainActor final class Tally {
    static let shared = Tally()
    var total = 0
}

struct Badge: View {
    let total = Tally.shared.total

    var body: some View {
        Text("Total \(total)")
    }
}

struct ContentView: View {
    @State private var taps = 0

    var body: some View {
        VStack {
            Badge()
            Button("Bump \(taps)") {
                Tally.shared.total += 1
                taps += 1
            }
        }
    }
}
