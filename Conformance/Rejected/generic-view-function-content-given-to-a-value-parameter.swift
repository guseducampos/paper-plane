import SwiftUI

struct Inner<Content: View>: View {
    let content: Content

    var body: some View { content.padding() }
}

struct Outer<Content: View>: View {
    @ViewBuilder let content: () -> Content

    var body: some View {
        Inner(content: content)
    }
}

struct ContentView: View {
    var body: some View { Outer { Text("a") } }
}
