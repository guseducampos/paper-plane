import SwiftUI

@Observable
final class Cart {
    var items: [String] = []

    func add(_ item: String) {
        items.append(item)
    }
}

struct Shelf: View {
    @Environment(Cart.self) private var cart

    var body: some View {
        HStack {
            Button("Apple") { cart.add("apple") }
            Button("Pear") { cart.add("pear") }
        }
    }
}

struct Badge: View {
    @Environment(Cart.self) private var cart

    var body: some View {
        Text("\(cart.items.count) items: \(cart.items.joined(separator: ", "))")
    }
}

struct ContentView: View {
    @State private var cart = Cart()

    var body: some View {
        VStack {
            Shelf()
            Badge()
        }
        .environment(cart)
    }
}
