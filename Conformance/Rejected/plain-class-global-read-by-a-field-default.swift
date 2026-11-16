import SwiftUI

@MainActor final class Tally {
    var total = 0
}

let tally = Tally()

struct Badge: View {
    let total = tally.total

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
                tally.total += 1
                taps += 1
            }
        }
    }
}
