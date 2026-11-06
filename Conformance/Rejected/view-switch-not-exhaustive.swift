import SwiftUI

enum Mode { case a, b, c }

struct ContentView: View {
    let mode = Mode.a

    var body: some View {
        switch mode {
        case .a: Text("A")
        case .b: Text("B")
        }
    }
}
