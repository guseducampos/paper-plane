import SwiftUI

struct Ticker: View {
    @State private var count = 0

    var body: some View {
        Text("\(count)").onTapGesture { count += 1 }
    }
}

struct Badge: View {
    var body: some View {
        HStack {
            Ticker()
        }
    }
}

struct TickingButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack {
            configuration.label
            Badge()
        }
        .opacity(configuration.isPressed ? 0.5 : 1)
    }
}

struct ContentView: View {
    var body: some View {
        Button("Go") {}.buttonStyle(TickingButtonStyle())
    }
}
