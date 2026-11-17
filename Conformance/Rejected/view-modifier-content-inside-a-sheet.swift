import SwiftUI

struct Counter: View {
    @State private var count = 0

    var body: some View {
        Button("Count \(count)") { count += 1 }
    }
}

struct InSheet: ViewModifier {
    @State private var isPresented = false

    func body(content: Content) -> some View {
        Button("Open") { isPresented = true }
            .sheet(isPresented: $isPresented) {
                content
            }
    }
}

struct ContentView: View {
    var body: some View {
        Counter().modifier(InSheet())
    }
}
