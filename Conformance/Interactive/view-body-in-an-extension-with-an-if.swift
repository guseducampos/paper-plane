import SwiftUI

struct Counter: View {
    let title: String
    @State private var count = 0

    var body: some View {
        Button("\(title) \(count)") {
            count += 1
        }
    }
}

struct Switcher: View {
    let first: Bool
}

extension Switcher {
    var body: some View {
        if first { Counter(title: "A") } else { Counter(title: "B") }
    }
}

struct ContentView: View {
    @State private var first = true

    var body: some View {
        VStack {
            Button("Switch") {
                first.toggle()
            }
            Switcher(first: first)
        }
    }
}
