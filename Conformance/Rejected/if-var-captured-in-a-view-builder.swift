import SwiftUI

struct ContentView: View {
    let start: Int? = 0

    var body: some View {
        VStack {
            if var taps = start {
                Button("Tap") {
                    taps += 1
                    print(taps)
                }
            }
        }
    }
}
