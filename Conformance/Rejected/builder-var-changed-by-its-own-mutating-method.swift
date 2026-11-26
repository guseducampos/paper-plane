import SwiftUI

struct Tally {
    var count = 0

    mutating func bump() -> Int {
        count += 1
        return count
    }
}

struct ContentView: View {
    var body: some View {
        VStack {
            var tally = Tally()
            let first = tally.bump()
            Text("\(first)")
        }
    }
}
