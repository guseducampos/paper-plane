import SwiftUI

struct Card<Content: View>: View {
    @ViewBuilder let content: () -> Content
    var body: some View { VStack { content() } }
}

struct ContentView: View {
    let start: Int? = 0
    var body: some View {
        Card {
            if var taps = start {
                Button("Tap") {
                    taps += 1
                    print(taps)
                }
            }
        }
    }
}
