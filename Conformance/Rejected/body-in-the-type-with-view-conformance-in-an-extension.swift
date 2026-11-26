import SwiftUI

struct Pair {
    var body: some View {
        Text("a")
        Text("b")
    }
}

extension Pair: View {}

struct ContentView: View {
    var body: some View {
        Pair()
    }
}
