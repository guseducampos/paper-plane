import SwiftUI

struct ContentView: View {
    @State private var path: [Int] = []

    var body: some View {
        NavigationStack(path: $path) {
            VStack(spacing: 6) {
                Text("Root, depth \(path.count)")
                Button("Show") { path.append(path.count + 1) }
            }
            .navigationDestination(for: Int.self) { number in
                VStack(spacing: 6) {
                    Text("Screen \(number)")
                    Button("Close") { path.removeLast() }
                }
                .onAppear { print("appear \(number)") }
                .onDisappear { print("disappear \(number)") }
            }
        }
        .onChange(of: path) { print("path \(path)") }
        .frame(width: 320, height: 200)
    }
}
