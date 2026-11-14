import SwiftUI

struct ContentView: View {
    @State private var open = true

    var body: some View {
        List {
            Section("s", isExpanded: $open) {
                Text("a")
            }
        }
    }
}
