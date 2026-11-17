import SwiftUI

struct Ticker: View {
    @State private var count = 0

    var body: some View {
        Text("\(count)").onTapGesture { count += 1 }
    }
}

struct Ticking: ViewModifier {
    func body(content: Content) -> some View {
        HStack {
            content
            Ticker()
        }
    }
}

struct Pill: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .modifier(Ticking())
            .opacity(configuration.isPressed ? 0.5 : 1)
    }
}

struct ContentView: View {
    var body: some View {
        Button("Go") {}.buttonStyle(Pill())
    }
}
