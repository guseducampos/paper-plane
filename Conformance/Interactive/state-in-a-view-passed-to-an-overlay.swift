import SwiftUI

struct Counter: View {
    @State private var count = 0

    var body: some View {
        Button("Child \(count)") { count += 1 }
    }
}

struct ContentView: View {
    @State private var outer = 0

    var body: some View {
        VStack(spacing: 40) {
            Button("Parent \(outer)") { outer += 1 }
            Text("Base \(outer)")
                .frame(width: 200, height: 60)
                .overlay(Counter(), alignment: .bottom)
        }
        .padding()
    }
}
