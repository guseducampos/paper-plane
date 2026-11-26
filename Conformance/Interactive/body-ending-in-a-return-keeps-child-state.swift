import SwiftUI

struct Counter: View {
    @State private var count = 0

    var body: some View {
        let label = "Count"
        return Button("\(label) \(count)") {
            count += 1
            print("count", count)
        }
    }
}

struct ContentView: View {
    @State private var taps = 0

    var body: some View {
        var heading = "Taps"
        heading += " \(taps)"
        return VStack {
            Button(heading) {
                taps += 1
                print("taps", taps)
            }
            Counter()
        }
        .padding()
    }
}
