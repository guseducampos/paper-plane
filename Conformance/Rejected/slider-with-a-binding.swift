import SwiftUI

struct ContentView: View {
    @State private var level = 0.5

    var body: some View {
        Slider(value: $level)
    }
}
