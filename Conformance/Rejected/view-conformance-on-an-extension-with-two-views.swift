import SwiftUI

struct Pair {
    let name: String
}

extension Pair: View {
    var body: some View {
        Text(name)
        Text(name.uppercased())
    }
}

struct ContentView: View {
    var body: some View {
        VStack {
            Pair(name: "pair")
        }
        .padding()
    }
}
