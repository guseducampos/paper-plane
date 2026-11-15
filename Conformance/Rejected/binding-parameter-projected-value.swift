import SwiftUI

struct ContentView: View {
    @State private var n = 0.0

    func helper(_ value: Binding<Double>) -> some View {
        Slider(value: value.projectedValue)
    }

    var body: some View {
        helper($n)
    }
}
