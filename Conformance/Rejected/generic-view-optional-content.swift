import SwiftUI

struct Card<Content: View>: View {
    let content: Optional<Content>

    var body: some View { Text(content == nil ? "none" : "some") }
}

struct ContentView: View {
    var body: some View { Card<Text>(content: nil) }
}
