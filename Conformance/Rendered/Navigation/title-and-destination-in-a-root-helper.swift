import SwiftUI

struct ContentView: View {
    var body: some View {
        NavigationStack {
            content
        }
    }

    private var content: some View {
        VStack {
            Text("Hello")
            NavigationLink("Open", value: 3)
        }
        .padding()
        .navigationTitle("Home")
        .toolbar {
            Text("Tools")
        }
        .navigationDestination(for: Int.self) { number in
            Text("Number \(number)")
        }
    }
}
