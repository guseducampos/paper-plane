import SwiftUI

enum Mode { case a, b }

struct ContentView: View {
    let mode = Mode.a
    var body: some View {
        if case .a = mode { Text("a") }
    }
}
