import SwiftUI

struct ContentView: View {
    @State private var picked: String?

    var body: some View {
        List(selection: $picked) {
            Text("a").tag("a")
        }
    }
}
