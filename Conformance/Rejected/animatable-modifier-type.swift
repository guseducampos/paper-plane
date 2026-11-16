import SwiftUI

struct Shake: AnimatableModifier {
    var animatableData: Double

    func body(content: Content) -> some View {
        content.offset(x: animatableData)
    }
}

struct ContentView: View {
    var body: some View {
        Text("x")
    }
}
