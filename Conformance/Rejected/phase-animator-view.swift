import SwiftUI

struct ContentView: View {
    var body: some View {
        PhaseAnimator([1.0, 1.5]) { scale in
            Text("x").scaleEffect(scale)
        }
    }
}
