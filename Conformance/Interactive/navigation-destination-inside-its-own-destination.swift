import SwiftUI

struct NumberView: View {
    let number: Int

    var body: some View {
        VStack {
            Text("Number \(number)")
            NavigationLink("Next", value: number + 1)
        }
        .padding()
        .navigationDestination(for: Int.self) { next in
            NumberView(number: next)
        }
        .onAppear { print("appear \(number)") }
    }
}

struct ContentView: View {
    var body: some View {
        NavigationStack {
            NumberView(number: 0)
        }
    }
}
