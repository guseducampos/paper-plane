import SwiftUI

struct Ticker: View {
    @State private var count = 0

    var body: some View {
        Text("\(count)").onTapGesture { count += 1 }
    }
}

struct TickingLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack {
            configuration.title
            Ticker()
        }
    }
}

struct Pill: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .labelStyle(TickingLabelStyle())
            .opacity(configuration.isPressed ? 0.5 : 1)
    }
}

struct ContentView: View {
    var body: some View {
        Button {} label: {
            Label("Go", systemImage: "play")
        }
        .buttonStyle(Pill())
    }
}
