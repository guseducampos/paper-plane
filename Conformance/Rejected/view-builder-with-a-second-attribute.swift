import SwiftUI

struct ContentView: View {
    @ViewBuilder @MainActor
    var label: some View {
        Text("a")
    }
    var body: some View {
        label
    }
}
