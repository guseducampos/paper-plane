import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack {
            var taps = 0
            Button("Tap") {
                taps += 1
                print(taps)
            }
        }
    }
}
