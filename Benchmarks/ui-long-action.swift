import SwiftUI

func spin(_ count: Int) -> Int {
    var total = 0
    var i = 0
    while i < count {
        total += i % 7
        i += 1
    }
    return total
}

struct ContentView: View {
    @State private var presses = 0
    @State private var total = 0

    var body: some View {
        VStack {
            Button("Run") {
                total = spin(3_000_000)
                presses += 1
            }
            Text("Presses \(presses)")
            Text("Total \(total)")
        }
        .padding()
    }
}
