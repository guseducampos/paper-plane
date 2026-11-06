import SwiftUI

enum Mode {
    case first
    case second
}

struct Counter: View {
    let name: String
    @State private var taps = 0

    var body: some View {
        Button("\(name) \(taps)") { taps += 1 }
    }
}

struct ContentView: View {
    @State private var mode = Mode.first

    var body: some View {
        VStack {
            Button("Switch") {
                switch mode {
                case .first: mode = .second
                case .second: mode = .first
                }
            }
            switch mode {
            case .first:
                Counter(name: "First")
            case .second:
                Text("Second")
            }
        }
        .frame(width: 200)
    }
}
