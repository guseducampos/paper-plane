import SwiftUI

struct ContentView: View {
    var body: some View {
        framed {
            var taps = 0
            Button("Tap") {
                taps += 1
                print(taps)
            }
        }
    }

    func framed(@ViewBuilder _ content: () -> some View) -> some View {
        content().border(Color.red)
    }
}
