import SwiftUI

struct ContentView: View {
    @State private var taps = 0

    var body: some View {
        VStack {
            Text(String(3 * 2))
            Button("Tap") { taps += 1 }
            Text("\(taps)")
        }
    }
}
