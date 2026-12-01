import SwiftUI

struct Detail: View {
    let number: Int
    @State private var loaded = false

    var body: some View {
        Text(loaded ? "Loaded \(number)" : "Loading \(number)")
            .onAppear { loaded = true }
    }
}

struct ContentView: View {
    @State private var number: Int?

    var body: some View {
        NavigationStack {
            Button("Show") { number = 7 }
                .navigationDestination(item: $number) { value in Detail(number: value) }
        }
        .frame(width: 320, height: 200)
    }
}
