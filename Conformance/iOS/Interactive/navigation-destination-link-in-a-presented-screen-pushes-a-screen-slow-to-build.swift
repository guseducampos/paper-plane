import SwiftUI

struct Heavy: View {
    var body: some View {
        Text("Heavy \(total)")
            .onAppear { print("appear heavy") }
            .onDisappear { print("disappear heavy") }
    }

    private var total: Int {
        var sum = 0
        for value in 0..<3_000_000 {
            sum += value % 7
        }
        return sum
    }
}

struct ContentView: View {
    @State private var showing = false

    var body: some View {
        NavigationStack {
            Button("Show") { showing = true }
                .navigationDestination(isPresented: $showing) {
                    NavigationLink("Heavy") { Heavy() }
                        .onAppear { print("appear shown") }
                        .onDisappear { print("disappear shown") }
                }
        }
    }
}
