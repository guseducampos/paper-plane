import SwiftUI

struct Pair: View {
    var body: some View {
        Text("first")
        Text("second")
    }
}

struct ContentView: View {
    @State private var taps = 0

    var body: some View {
        VStack {
            Pair()
                .onAppear {
                    print("appear")
                }
            Button("Tap \(taps)") {
                taps += 1
            }
        }
    }
}
