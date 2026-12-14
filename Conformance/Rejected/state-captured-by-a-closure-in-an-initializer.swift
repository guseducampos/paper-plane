import SwiftUI

struct Counter: View {
    @State private var count = 0
    var current: () -> Int = { 0 }

    init() {
        current = { count }
    }

    var body: some View {
        Text("count \(current())")
    }
}

struct ContentView: View {
    var body: some View {
        Counter()
    }
}
