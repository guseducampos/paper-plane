import SwiftUI

struct NumberScreen: View {
    let number: Int
    @Binding var counter: Int

    var body: some View {
        VStack(spacing: 6) {
            Text("Number \(number), counter \(counter)")
            Button("Bump") { counter += 1 }
        }
        .onChange(of: counter) { print("screen sees \(counter)") }
    }
}

struct ContentView: View {
    @State private var counter = 0

    var body: some View {
        NavigationStack {
            VStack(spacing: 6) {
                Text("Root")
                NavigationLink("One", value: 1)
            }
            .navigationDestination(for: Int.self) { number in
                NumberScreen(number: number, counter: $counter)
            }
        }
        .onChange(of: counter) { print("root sees \(counter)") }
        .frame(width: 320, height: 200)
    }
}
