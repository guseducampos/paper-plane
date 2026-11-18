import SwiftUI

struct Repeat<Extra, Content: View>: View {
    let extra: Extra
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
        Repeat(extra: 0, count: 3) { index in Text("Row \(index)") }
    }
}
