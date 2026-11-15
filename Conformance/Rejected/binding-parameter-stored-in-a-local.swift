import SwiftUI

struct ContentView: View {
    @State private var n = 0.0

    @ViewBuilder
    func helper(_ value: Binding<Double>) -> some View {
        let copy = value
        Slider(value: copy)
    }

    var body: some View {
        helper($n)
    }
}
