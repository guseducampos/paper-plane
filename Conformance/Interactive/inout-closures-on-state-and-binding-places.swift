import SwiftUI

struct Tally {
    var total = 0
    mutating func apply(_ change: (inout Int) -> Void) {
        change(&total)
    }
}

struct Bumper: View {
    @Binding var counts: [Int]

    var body: some View {
        Button("Bump binding") {
            let bump: (inout Int) -> Void = { $0 += counts.count }
            bump(&counts[1])
            print(counts)
        }
    }
}

struct ContentView: View {
    @State private var counts = [1, 2, 3]
    @State private var tally = Tally()

    var body: some View {
        VStack {
            Text("\(counts.map(String.init).joined(separator: " ")) \(tally.total)")
            Button("Bump state") {
                let bump: (inout Int) -> Void = { $0 += counts.count }
                bump(&counts[0])
                print(counts)
            }
            Bumper(counts: $counts)
            Button("Tally") {
                tally.apply { $0 += 10 }
                print(tally.total)
            }
        }
    }
}
