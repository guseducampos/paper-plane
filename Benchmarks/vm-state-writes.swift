import SwiftUI

@Observable
final class Tally {
    var total = 0
}

struct ContentView: View {
    @State private var count = 0
    @State private var tally = Tally()

    var body: some View {
        Button("Count \(count) total \(tally.total)") {
            for _ in 0..<5_000_000 {
                count += 1
                tally.total += 1
            }
        }
    }
}
