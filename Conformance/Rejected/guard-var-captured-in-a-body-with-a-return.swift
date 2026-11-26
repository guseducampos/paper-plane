import SwiftUI

struct ContentView: View {
    let start: Int? = 0

    var body: some View {
        guard var taps = start else {
            return Button("None") {}
        }
        return Button("Tap") {
            taps += 1
            print(taps)
        }
    }
}
