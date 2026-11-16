import SwiftUI

final class Tally {
    var total = 0
}

let tally = Tally()

struct ContentView: View {
    var body: some View {
        Button("Total \(tally.total)") {
            tally.total += 1
        }
    }
}
