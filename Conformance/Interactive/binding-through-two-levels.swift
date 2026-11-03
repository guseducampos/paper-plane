import SwiftUI

struct Inner: View {
    @Binding var text: String

    var body: some View {
        Button("Grow") { text += "x" }
    }
}

struct Outer: View {
    @Binding var text: String

    var body: some View {
        VStack {
            Text(text)
            Inner(text: $text)
        }
    }
}

struct ContentView: View {
    @State private var text = "a"

    var body: some View {
        Outer(text: $text)
    }
}
