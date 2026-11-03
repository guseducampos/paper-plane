import SwiftUI

struct Row: View {
    @State private var on = false

    var body: some View {
        Text("a")
    }
}

struct ContentView: View {
    var body: some View {
        Row()
    }
}
