import SwiftUI

struct ContentView: View {
    @State private var picked = 1
    var body: some View {
        List(selection: $picked) {
            Text("a").tag(1)
        }
    }
}
