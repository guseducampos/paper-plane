import SwiftUI

struct ContentView: View {
    @State private var isShown = false

    var body: some View {
        Text("a")
            .sheet(isPresented: $isShown) {
                var taps = 0
                Button("Tap") {
                    taps += 1
                    print(taps)
                }
            }
    }
}
