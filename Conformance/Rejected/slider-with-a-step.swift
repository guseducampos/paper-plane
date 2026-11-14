import SwiftUI

struct ContentView: View {
    @State private var brightness = 40.0

    var body: some View {
        Slider(value: $brightness, in: 0...100, step: 5)
    }
}
