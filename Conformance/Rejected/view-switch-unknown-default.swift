import SwiftUI

enum Mode { case a, b }

struct ContentView: View {
    let mode = Mode.a

    var body: some View {
        switch mode {
        case .a: Text("A")
        case .b: Text("B")
        @unknown default: Text("Other")
        }
    }
}
