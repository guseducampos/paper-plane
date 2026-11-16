import SwiftUI

struct ContentView: View {
    @State private var status = "Load"

    func load() async {
        status = "Loaded"
    }

    var body: some View {
        Button(status, action: load)
    }
}
