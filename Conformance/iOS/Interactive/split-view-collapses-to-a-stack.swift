import SwiftUI

struct ContentView: View {
    @State private var selection: String?
    private let colors = ["Red", "Green", "Blue"]

    var body: some View {
        NavigationSplitView {
            List(colors, id: \.self, selection: $selection) { color in
                Text(color)
            }
            .navigationTitle("Colors")
        } detail: {
            if let selection {
                Text("Picked \(selection)")
            } else {
                Text("Pick a color")
            }
        }
        .onChange(of: selection) { _, newValue in print("selection", newValue ?? "none") }
    }
}
