import SwiftUI

struct Counter: View {
    @State private var count = 0

    init() {
        print(count)
    }

    var body: some View {
        Text("\(count)")
    }
}

struct ContentView: View {
    var body: some View {
        Counter()
    }
}
