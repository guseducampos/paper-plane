import SwiftUI

struct ContentView: View {
    @State private var picked: Set<Int> = []
    var body: some View {
        List(selection: $picked) {
            Text("a").tag(1)
        }
    }
}
