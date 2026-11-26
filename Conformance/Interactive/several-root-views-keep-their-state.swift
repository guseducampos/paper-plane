import SwiftUI

struct Pair: View {
    @State private var left = 0
    @State private var right = 0

    var body: some View {
        Button("left \(left)") {
            left += 1
            print("left", left)
        }
        let label = "right"
        Button("\(label) \(right)") {
            right += 1
            print("right", right)
        }
    }
}

struct ContentView: View {
    @State private var refreshes = 0

    var body: some View {
        VStack {
            Button("Refresh \(refreshes)") {
                refreshes += 1
                print("refresh", refreshes)
            }
            Pair()
            rows
        }
        .padding()
    }

    @ViewBuilder
    var rows: some View {
        Text("Refreshed \(refreshes)")
        Pair()
    }
}
