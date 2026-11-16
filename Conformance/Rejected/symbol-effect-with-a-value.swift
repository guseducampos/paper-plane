import SwiftUI

struct ContentView: View {
    @State private var taps = 0

    var body: some View {
        Image(systemName: "bell")
            .symbolEffect(.bounce, value: taps)
    }
}
