import SwiftUI

struct Tally: View {
    let name: String
    @State private var count = 0

    var body: some View {
        Button("\(name) \(count)") {
            count += 1
        }
    }
}

struct ContentView: View {
    func tally(_ name: String) -> some View {
        Tally(name: name).padding(2)
    }

    var body: some View {
        VStack {
            tally("A")
            tally("B")
        }
    }
}
