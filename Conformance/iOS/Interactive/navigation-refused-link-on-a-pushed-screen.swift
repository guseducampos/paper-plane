import SwiftUI

struct NumberScreen: View {
    let number: Int

    var body: some View {
        VStack(spacing: 6) {
            Text("Screen \(number)")
            NavigationLink("Next number", value: number + 1)
            NavigationLink("Word", value: "word \(number)")
        }
        .onAppear { print("appear \(number)") }
        .onDisappear { print("disappear \(number)") }
    }
}

struct ContentView: View {
    @State private var path: [Int] = []

    var body: some View {
        NavigationStack(path: $path) {
            VStack(spacing: 6) {
                Text("Depth \(path.count)")
                NavigationLink("First", value: 1)
            }
            .navigationDestination(for: Int.self) { number in
                NumberScreen(number: number)
            }
            .navigationDestination(for: String.self) { word in
                Text(word)
                    .onAppear { print("appear \(word)") }
            }
        }
        .onChange(of: path) { print("path \(path)") }
        .frame(width: 320, height: 200)
    }
}
