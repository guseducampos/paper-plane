import SwiftUI

struct ContentView: View {
    @State private var volume = 0.5

    var body: some View {
        Slider(value: $volume, in: 0..<1)
    }
}
