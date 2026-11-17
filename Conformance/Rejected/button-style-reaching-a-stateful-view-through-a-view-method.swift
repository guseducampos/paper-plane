import SwiftUI

struct Ticker: View {
    @State private var count = 0

    var body: some View {
        Text("\(count)").onTapGesture { count += 1 }
    }
}

extension View {
    func ticking() -> some View {
        HStack {
            self
            Ticker()
        }
    }
}

struct Pill: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .ticking()
            .opacity(configuration.isPressed ? 0.5 : 1)
    }
}

struct ContentView: View {
    var body: some View {
        Button("Go") {}.buttonStyle(Pill())
    }
}
