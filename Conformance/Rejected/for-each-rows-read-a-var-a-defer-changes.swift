import SwiftUI
struct ContentView: View {
    var body: some View {
        var label = "before"
        defer { label = "after" }
        return VStack { ForEach(0..<1, id: \.self) { _ in Text(label) } }
    }
}
