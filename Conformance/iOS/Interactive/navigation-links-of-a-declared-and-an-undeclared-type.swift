import SwiftUI

struct Fruit: Hashable {
    let name: String
}

struct ContentView: View {
    var body: some View {
        NavigationStack {
            VStack(spacing: 6) {
                NavigationLink("Number", value: 7)
                NavigationLink("Fruit", value: Fruit(name: "Pear"))
                NavigationLink("Text", value: "seven")
            }
            .navigationDestination(for: Fruit.self) { fruit in
                Text("Fruit \(fruit.name)")
                    .onAppear { print("appear \(fruit.name)") }
                    .onDisappear { print("disappear \(fruit.name)") }
            }
        }
        .frame(width: 320, height: 200)
    }
}
