import SwiftUI

struct Counter: View {
    @State private var count = 0

    init(start: Int) {
        count = start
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
