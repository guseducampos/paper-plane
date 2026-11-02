import SwiftUI

struct ContentView: View {
    @State private var taps = 0

    var body: some View {
        VStack {
            Text("\(taps)")
            Button("Tap") {
                taps += 1
                print("tap", taps)
            }
        }
    }
}
