import SwiftUI

struct ContentView: View {
    @State private var color = Color.red

    var body: some View {
        GeometryReader { proxy in Text("a") }
    }
}
