import SwiftUI

struct ContentView: View {
    @State private var hovering = false

    var body: some View {
        Text("x")
            .onHover { inside in hovering = inside }
    }
}
