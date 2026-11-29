import SwiftUI

struct ContentView: View {
    @State private var path: [Int] = []

    var body: some View {
        NavigationStack(path: $path) {
            VStack(spacing: 6) {
                Text("Depth \(path.count)")
                NavigationLink("Text link", value: "text")
                NavigationLink("Number link", value: 1)
            }
            .navigationDestination(for: Int.self) { number in
                Text("Screen \(number)")
                    .onAppear { print("appear \(number)") }
            }
            .navigationDestination(for: String.self) { text in
                Text("Text \(text)")
                    .onAppear { print("appear \(text)") }
            }
        }
        .frame(width: 320, height: 200)
    }
}
