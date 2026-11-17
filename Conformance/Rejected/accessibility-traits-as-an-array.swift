import SwiftUI

struct ContentView: View {
    var body: some View {
        Button("Play") { }
            .accessibilityAddTraits([.isButton, .startsMediaSession])
    }
}
