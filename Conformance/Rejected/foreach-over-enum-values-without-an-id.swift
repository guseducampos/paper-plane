import SwiftUI

enum Shade {
    case light
    case dark
}

struct ContentView: View {
    var body: some View {
        ForEach([Shade.light, Shade.dark]) { shade in
            Text("a")
        }
    }
}
