import SwiftUI

struct ContentView: View {
    let start: Int? = 0

    var body: some View {
        VStack {
            switch start {
            case .some(var taps):
                Button("Tap") {
                    taps += 1
                    print(taps)
                }
            case .none:
                Text("none")
            }
        }
    }
}
