import SwiftUI

struct Highlight: ViewModifier {
    var color = Color.yellow {
        didSet { print("color") }
    }

    func body(content: Content) -> some View {
        content.background(color)
    }
}

struct ContentView: View {
    var body: some View {
        Text("a").modifier(Highlight())
    }
}
