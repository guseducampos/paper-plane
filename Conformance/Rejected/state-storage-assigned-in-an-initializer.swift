import SwiftUI

struct Counter: View {
    @State private var count = 0

    init(start: Int) {
        _count = State(initialValue: start)
    }

    var body: some View {
        Text("\(count)")
    }
}

struct ContentView: View {
    var body: some View {
        Counter(start: 3)
    }
}
