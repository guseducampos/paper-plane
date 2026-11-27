import SwiftUI

struct ContentView: View {
    @State private var path: [Int] = Array(0..<100_000)

    var body: some View {
        NavigationStack(path: $path) {
            Text("Root")
                .navigationDestination(for: Int.self) { number in
                    Text("Screen \(number)")
                }
        }
    }
}
