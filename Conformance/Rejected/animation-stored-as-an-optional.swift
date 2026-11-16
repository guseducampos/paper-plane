import SwiftUI

struct ContentView: View {
    @State private var on = false
    let chosen: Animation? = .easeIn

    var body: some View {
        Text("x")
            .animation(chosen, value: on)
    }
}
