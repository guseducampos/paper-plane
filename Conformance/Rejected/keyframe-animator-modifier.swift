import SwiftUI

struct ContentView: View {
    @State private var taps = 0

    var body: some View {
        Text("x")
            .keyframeAnimator(initialValue: 1.0, trigger: taps) { content, value in
                content.scaleEffect(value)
            } keyframes: { _ in
                LinearKeyframe(2.0, duration: 0.2)
            }
    }
}
