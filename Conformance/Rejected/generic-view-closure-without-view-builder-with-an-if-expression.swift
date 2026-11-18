import SwiftUI

struct Card<Content: View>: View {
    let content: () -> Content

    var body: some View { content() }
}

struct ContentView: View {
    @State private var flag = true

    var body: some View {
        Card {
            if flag { Text("a") } else { Text("b") }
        }
    }
}
