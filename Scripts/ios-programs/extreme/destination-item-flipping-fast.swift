import SwiftUI

struct ContentView: View {
    @State private var selected: Int?
    @State private var rounds = 0

    var body: some View {
        NavigationStack {
            Text("Rounds \(rounds)")
                .navigationDestination(item: $selected) { number in
                    Text("Item \(number)")
                }
        }
        .task {
            while !Task.isCancelled && rounds < 200 {
                selected = rounds % 2
                rounds += 1
                try? await Task.sleep(for: .milliseconds(10))
            }
        }
    }
}
