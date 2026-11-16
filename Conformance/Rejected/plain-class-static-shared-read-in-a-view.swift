import SwiftUI

@MainActor final class Tally {
    static let shared = Tally()
    var total = 0
}

struct ContentView: View {
    var body: some View {
        VStack {
            Text("Total \(Tally.shared.total)")
            Button("Bump") { Tally.shared.total += 1 }
        }
    }
}
