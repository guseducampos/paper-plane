import SwiftUI

struct ContentView: View {
    @State private var count = 3

    var body: some View {
        Stepper("Count", value: $count, in: 0...2_000_000_000)
    }
}
