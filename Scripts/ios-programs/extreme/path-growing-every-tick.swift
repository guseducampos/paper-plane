import SwiftUI

struct ContentView: View {
    @State private var path: [Int] = []

    var body: some View {
        NavigationStack(path: $path) {
            Text("Root")
                .navigationDestination(for: Int.self) { number in
                    Text("Screen \(number)")
                }
        }
        .task {
            while !Task.isCancelled && path.count < 1_000 {
                path.append(contentsOf: path.count..<path.count + 10)
                try? await Task.sleep(for: .milliseconds(5))
            }
        }
    }
}
