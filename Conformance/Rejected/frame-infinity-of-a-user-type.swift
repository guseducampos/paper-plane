import SwiftUI

enum CGFloat {
    case a
}

struct ContentView: View {
    var body: some View {
        Text("a").frame(maxWidth: CGFloat.infinity)
    }
}
