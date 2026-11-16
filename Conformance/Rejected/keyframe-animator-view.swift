import SwiftUI

struct ContentView: View {
    @State private var taps = 0

    var body: some View {
        KeyframeAnimator(initialValue: 1.0, trigger: taps) { value in
            Text("x").scaleEffect(value)
        } keyframes: { _ in
            LinearKeyframe(2.0, duration: 0.2)
        }
    }
}
