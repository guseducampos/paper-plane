import SwiftUI

let padding: Int? = 4

struct ContentView: View {
    var body: some View {
        Text(label())
    }

    func label() -> String {
        if let padding { return "\(padding)" }
        return "none"
    }
}
