import SwiftUI

struct ContentView: View {
    var body: some View {
        NavigationStack {
            List {
                NavigationLink("Number 3", value: 3)
                NavigationLink("Text three", value: "three")
                NavigationLink(value: "four") {
                    Label("Text four", systemImage: "star")
                }
                Text("Plain row")
            }
            .navigationTitle("Links")
            .navigationDestination(for: Int.self) { number in
                Text("Screen \(number)")
                    .onAppear { print("appear \(number)") }
                    .onDisappear { print("disappear \(number)") }
            }
        }
    }
}
