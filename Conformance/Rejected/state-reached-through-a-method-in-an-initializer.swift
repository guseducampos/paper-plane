import SwiftUI

struct Counter: View {
    @State private var count = 0

    init() {
        reset()
    }

    func reset() {
        count = 5
    }

    var body: some View {
        Text("count \(count)")
    }
}

struct ContentView: View {
    var body: some View {
        Counter()
    }
}
