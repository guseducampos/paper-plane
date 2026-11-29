import SwiftUI

struct Screen: View {
    let number: Int
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 6) {
            Text("Screen \(number)")
            Button("Close") { dismiss() }
        }
    }
}

struct ContentView: View {
    @State private var path: [Int] = []

    var body: some View {
        NavigationStack(path: $path) {
            VStack(spacing: 6) {
                Text("Root, depth \(path.count)")
                Button("Show") { path.append(path.count + 1) }
            }
            .navigationDestination(for: Int.self) { number in
                Screen(number: number)
            }
        }
        .frame(width: 320, height: 200)
    }
}
