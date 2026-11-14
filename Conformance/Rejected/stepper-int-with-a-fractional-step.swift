import SwiftUI

struct ContentView: View {
    @State private var count = 3

    var body: some View {
        Stepper("Count", value: $count, step: 0.5)
    }
}
