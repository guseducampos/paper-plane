import SwiftUI

struct ContentView: View {
    @State private var level = 3

    var body: some View {
        Slider(value: $level, in: 0...10)
    }
}
