import SwiftUI

final class Counter {
    var count = 0
}

struct ContentView: View {
    @State private var counter = Counter()

    var body: some View {
        Button("Count \(counter.count)") {
            counter.count += 1
        }
    }
}
