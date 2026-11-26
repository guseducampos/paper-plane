import SwiftUI

struct ContentView: View {
    var body: some View {
        var taps = 0
        return Button("Tap") {
            taps += 1
            print(taps)
        }
    }
}
