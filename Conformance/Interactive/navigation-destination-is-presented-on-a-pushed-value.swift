import SwiftUI

struct LeafScreen: View {
    let number: Int
    @Environment(\.dismiss) private var dismiss
    @State private var taps = 0

    var body: some View {
        VStack(spacing: 6) {
            Text("Leaf \(number), taps \(taps)")
            Button("Tap") { taps += 1 }
            Button("Dismiss leaf") { dismiss() }
        }
        .onAppear { print("appear leaf \(number)") }
        .onDisappear { print("disappear leaf \(number)") }
    }
}

struct NumberScreen: View {
    let number: Int
    @State private var showing = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 6) {
            Text("Number \(number), showing \(showing)")
            Button("Show leaf") { showing = true }
            Button("Back") { dismiss() }
        }
        .navigationDestination(isPresented: $showing) {
            LeafScreen(number: number)
        }
        .onChange(of: showing) { print("number \(number) showing \(showing)") }
        .onAppear { print("appear number \(number)") }
        .onDisappear { print("disappear number \(number)") }
    }
}

struct ContentView: View {
    var body: some View {
        NavigationStack {
            VStack(spacing: 6) {
                Text("Root")
                NavigationLink("One", value: 1)
            }
            .navigationDestination(for: Int.self) { number in
                NumberScreen(number: number)
            }
        }
        .frame(width: 320, height: 200)
    }
}
