import SwiftUI

struct ContentView: View {
    @State private var on = false

    var body: some View {
        Button("Go") {
            withAnimation(.easeInOut(duration: 2e9)) { on.toggle() }
        }
    }
}
