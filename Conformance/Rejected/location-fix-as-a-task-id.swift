import SwiftUI
import Capabilities

struct ContentView: View {
    @State private var fix: Location.Fix?

    var body: some View {
        Text("Locating")
            .task(id: fix) {
                print(fix == nil)
            }
    }
}
