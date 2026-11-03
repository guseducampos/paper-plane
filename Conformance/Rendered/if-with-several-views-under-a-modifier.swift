import SwiftUI

struct Pair: View {
    let show: Bool

    var body: some View {
        if show {
            Text("One")
            Text("Two")
        }
    }
}

struct ContentView: View {
    var body: some View {
        Pair(show: true).padding(10).background(Color.green)
    }
}
