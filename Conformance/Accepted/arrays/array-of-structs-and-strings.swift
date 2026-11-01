struct Item {
    var name: String
    var quantity: Int
    var price: Double
}
var cart = [
    Item(name: "pen", quantity: 3, price: 1.5),
    Item(name: "book", quantity: 1, price: 12.25),
    Item(name: "bag", quantity: 2, price: 30)
]
var total = 0.0
for item in cart {
    total += Double(item.quantity) * item.price
}
print(total)
cart[0].quantity += 2
cart[2].price /= 2
cart.append(Item(name: "cap", quantity: 4, price: 5))
var names = ""
for item in cart {
    names += item.name.uppercased() + ":" + String(item.quantity) + " "
}
print(names)
print(cart.count, cart[3].price * Double(cart[3].quantity))
cart[1] = Item(name: "novel", quantity: 2, price: 8)
print(cart[1].name, cart[1].quantity)
let last = cart.removeLast()
print(last.name, cart.count)
var strings = ["one", "two"]
strings.append("three")
print(strings, strings.count, strings[2].count)
var lengths = 0
for s in strings {
    lengths += s.count
}
print(lengths)
