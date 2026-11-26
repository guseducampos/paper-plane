import SwiftUI

struct Card<Content: View>: View {
    @ViewBuilder let content: () -> Content
    var body: some View { VStack { content() } }
}

struct ContentView: View {
    var body: some View {
        Card {
            var taps = 0
            Button("Tap") {
                taps += 1
                print(taps)
            }
        }
    }
}
