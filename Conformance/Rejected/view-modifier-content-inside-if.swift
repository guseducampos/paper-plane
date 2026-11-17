import SwiftUI

struct Dimmed: ViewModifier {
    let isDimmed: Bool

    @ViewBuilder
    func body(content: Content) -> some View {
        if isDimmed {
            content.opacity(0.5)
        } else {
            Text("hidden")
        }
    }
}

struct ContentView: View {
    var body: some View {
        Text("Maybe").modifier(Dimmed(isDimmed: true))
    }
}
