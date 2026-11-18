import SwiftUI

struct Repeat<Content: View>: View {
    let count: Int
    @ViewBuilder let content: (Int) -> Content

    var body: some View {
        VStack {
            ForEach(0..<count, id: \.self) { index in content(index) }
        }
    }
}

struct ContentView: View {
    var body: some View {
        Repeat(count: 3) { index in Text("Row \(index)") }
    }
}
