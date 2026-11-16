import SwiftUI

struct Fruit: Identifiable {
    let id: Int
    let name: String
}

struct ContentView: View {
    @State private var favorites = Set<Int>()
    @State private var taps: [String: Int] = [:]
    let fruits = [Fruit(id: 1, name: "Apple"), Fruit(id: 2, name: "Pear"), Fruit(id: 3, name: "Plum")]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(fruits) { fruit in
                Button(favorites.contains(fruit.id) ? "\(fruit.name) ★" : fruit.name) {
                    if favorites.contains(fruit.id) {
                        favorites.remove(fruit.id)
                    } else {
                        favorites.insert(fruit.id)
                    }
                    taps[fruit.name, default: 0] += 1
                }
            }
            Text("Favorites: \(favorites.sorted().map(String.init).joined(separator: ", "))")
            Text("Taps: \(taps.keys.sorted().map { "\($0) \(taps[$0] ?? 0)" }.joined(separator: ", "))")
        }
        .padding()
        .onChange(of: favorites) { print("favorites \(favorites.count)") }
    }
}
