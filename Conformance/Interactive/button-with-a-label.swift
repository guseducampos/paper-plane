import SwiftUI

struct ContentView: View {
    @State private var taps = 0

    var body: some View {
        Button(action: { taps += 2 }) {
            Text("Taps \(taps)")
        }
    }
}
