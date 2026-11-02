import SwiftUI

struct ContentView: View {
    @State private var label = "a"

    var body: some View {
        VStack {
            Text("Label: \(self.label)")
            Button("Grow") { self.label += "b" }
        }
    }
}
