import SwiftUI

struct Product: Identifiable {
    let id: Int
    let name: String
    let price: Double
}

struct CartLine: Identifiable {
    let id: Int
    let product: Product
    var quantity: Int
}

@Observable
class Cart {
    var lines: [CartLine] = []

    var total: Double {
        lines.reduce(0) { $0 + $1.product.price * Double($1.quantity) }
    }

    func add(_ product: Product) {
        if let i = lines.firstIndex(where: { $0.product.id == product.id }) {
            lines[i].quantity += 1
        } else {
            lines.append(CartLine(id: product.id, product: product, quantity: 1))
        }
    }

    func remove(_ line: CartLine) {
        lines.removeAll { $0.id == line.id }
    }
}

struct ContentView: View {
    @State private var cart = Cart()
    let products = [
        Product(id: 1, name: "Headphones", price: 99),
        Product(id: 2, name: "Keyboard", price: 59.5),
        Product(id: 3, name: "Mouse", price: 25)
    ]

    var body: some View {
        HStack(alignment: .top) {
            List(products) { p in
                HStack {
                    VStack(alignment: .leading) {
                        Text(p.name)
                        Text("$\(p.price, specifier: "%.2f")").foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button("Add") { cart.add(p) }
                }
            }
            VStack {
                Text("Cart").font(.headline)
                List(cart.lines) { line in
                    HStack {
                        Text("\(line.quantity)× \(line.product.name)")
                        Spacer()
                        Button(role: .destructive) {
                            cart.remove(line)
                        } label: {
                            Image(systemName: "trash")
                        }
                    }
                }
                Text("Total: $\(cart.total, specifier: "%.2f")").bold()
            }
        }
    }
}
