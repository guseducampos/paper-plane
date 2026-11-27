import SwiftUI

struct Ticking: ViewModifier {
    @State private var ticks = 0
    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    func body(content: Content) -> some View {
        content.overlay(Text("\(ticks)"))
            .onReceive(timer) { _ in ticks += 1 }
    }
}

struct ContentView: View {
    var body: some View {
        Text("Hi").modifier(Ticking())
    }
}
