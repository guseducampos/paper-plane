import SwiftUI

struct Row: View {
    func glow() -> Row { self }

    var body: some View {
        Text("a")
    }
}

struct ContentView: View {
    var body: some View {
        Row().glow()
    }
}
