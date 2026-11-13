import SwiftUI

struct ContentView: View {
    @State private var on = true
    var body: some View {
        Toggle("a", isOn: $on).tint(.ultraThinMaterial)
    }
}
