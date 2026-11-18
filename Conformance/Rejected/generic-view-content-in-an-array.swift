import SwiftUI

struct Stack<Content: View>: View {
    let items: [Content]

    var body: some View {
        VStack {
            ForEach(0..<items.count, id: \.self) { index in items[index] }
        }
    }
}

struct ContentView: View {
    var body: some View {
        Stack(items: [Text("a"), Text("b")])
    }
}
