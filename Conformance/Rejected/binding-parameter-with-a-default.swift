import SwiftUI

struct ContentView: View {
    @State private var n = 0.0

    func helper(_ value: Binding<Double> = .constant(1)) -> some View {
        Slider(value: value)
    }

    var body: some View {
        helper($n)
    }
}
