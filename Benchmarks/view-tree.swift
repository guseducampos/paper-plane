import SwiftUI

struct Branch: View {
    let depth: Int

    var body: some View {
        if depth > 0 {
            VStack {
                Branch(depth: depth - 1)
                Branch(depth: depth - 1)
                Button("Branch") {}
            }
        } else {
            Button("Leaf") {}
        }
    }
}

struct Chain: View {
    let depth: Int

    var body: some View {
        if depth > 0 {
            Chain(depth: depth - 1).padding(1)
        } else {
            Branch(depth: 10)
        }
    }
}

struct ContentView: View {
    @State private var presses = 0

    var body: some View {
        VStack {
            Button("Pressed \(presses)") { presses += 1 }
            Chain(depth: 40)
        }
    }
}
