import SwiftUI

struct ContentView: View {
    var body: some View {
        Text(label())
    }

    nonisolated func label() -> String {
        "hello"
    }
}
