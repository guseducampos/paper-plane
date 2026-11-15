import SwiftUI

struct ContentView: View {
    @GestureState private var isPressing = false

    var body: some View {
        Text(isPressing ? "Pressing" : "Idle")
    }
}
