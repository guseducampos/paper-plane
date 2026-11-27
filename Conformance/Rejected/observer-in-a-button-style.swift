import SwiftUI

struct Pill: ButtonStyle {
    var padding = 8.0 {
        didSet { print("padding") }
    }

    func makeBody(configuration: Configuration) -> some View {
        configuration.label.padding(padding)
    }
}

struct ContentView: View {
    var body: some View {
        Button("Go") {}.buttonStyle(Pill())
    }
}
