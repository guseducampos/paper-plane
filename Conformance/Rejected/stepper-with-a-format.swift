import SwiftUI

struct ContentView: View {
    @State private var count = 3
    @State private var volume = 0.5
    let lo = 0
    let hi = 10

    var body: some View {
        Stepper("n", value: $count, format: .number)
    }
}
