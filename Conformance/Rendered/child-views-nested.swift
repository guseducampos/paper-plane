import SwiftUI

struct Leaf: View {
    let value: Int

    var body: some View {
        Text("Leaf \(value)").bold()
    }
}

struct Branch: View {
    let base: Int

    var body: some View {
        VStack {
            Leaf(value: base)
            Leaf(value: base + 1)
        }
    }
}

struct ContentView: View {
    var body: some View {
        Branch(base: 3)
    }
}
