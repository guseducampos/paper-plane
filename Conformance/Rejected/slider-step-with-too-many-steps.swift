import SwiftUI

struct ContentView: View {
    @State private var minutes = 10.0

    var body: some View {
        Slider(value: $minutes, in: 5...30, step: 0.01)
    }
}
