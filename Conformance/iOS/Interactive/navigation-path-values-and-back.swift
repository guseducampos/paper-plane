import SwiftUI

struct Fruit: Hashable {
    let name: String
}

struct FruitDetail: View {
    let fruit: Fruit
    @State private var likes = 0

    var body: some View {
        VStack(spacing: 12) {
            Text("\(fruit.name) has \(likes) likes")
            Button("Like") {
                likes += 1
                print("like \(fruit.name) \(likes)")
            }
        }
        .navigationTitle(fruit.name)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { print("appear \(fruit.name)") }
        .onDisappear { print("disappear \(fruit.name)") }
    }
}

struct ContentView: View {
    @State private var path: [Fruit] = []
    @State private var visits = 0

    var body: some View {
        NavigationStack(path: $path) {
            List {
                Section("Fruits") {
                    NavigationLink("Apple", value: Fruit(name: "Apple"))
                    NavigationLink("Pear", value: Fruit(name: "Pear"))
                }
                Button("Open Plum from code") {
                    path.append(Fruit(name: "Plum"))
                    visits += 1
                }
                Text("Visits \(visits), depth \(path.count)")
            }
            .navigationTitle("Market")
            .navigationDestination(for: Fruit.self) { fruit in
                FruitDetail(fruit: fruit)
            }
        }
        .onChange(of: path) { _, newValue in
            print("path", newValue.map(\.name))
        }
    }
}
