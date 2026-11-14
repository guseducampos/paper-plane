import SwiftUI

struct ContentView: View {
    @State private var taps = 0

    var body: some View {
        let size = 5
        VStack {
            Text("\(size) \(taps)")
            Button("Tap") {
                taps += 1
            }
        }
    }
}
