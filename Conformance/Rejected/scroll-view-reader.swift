import SwiftUI

struct ContentView: View {
    @State private var color = Color.red

    var body: some View {
        ScrollViewReader { proxy in Text("a") }
    }
}
