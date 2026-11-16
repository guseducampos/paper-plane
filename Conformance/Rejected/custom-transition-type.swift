import SwiftUI

struct Fade: Transition {
    func body(content: Content, phase: TransitionPhase) -> some View {
        content.opacity(phase.isIdentity ? 1 : 0)
    }
}

struct ContentView: View {
    var body: some View {
        Text("x")
    }
}
