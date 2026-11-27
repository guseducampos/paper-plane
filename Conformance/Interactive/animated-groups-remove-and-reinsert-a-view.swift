import SwiftUI

struct Child: View {
    let value: Int
    @State private var taps = 0

    var body: some View {
        Button("Child \(value) taps \(taps)") { taps += 1 }
            .onAppear { print("appeared showing", value, "taps", taps) }
            .onDisappear { print("disappeared showing", value, "taps", taps) }
    }
}

struct ContentView: View {
    @State private var shown = true
    @State private var count = 0

    var body: some View {
        VStack {
            if shown { Child(value: count) }
            Button("Hide, count, show") {
                shown = false
                count += 1
                withAnimation(.linear(duration: 0.2)) { shown = true }
            }
        }
        .padding()
    }
}
