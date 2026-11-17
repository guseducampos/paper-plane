struct Donut: Equatable {
    let id: Int
    let name: String
}

let donuts = [
    Donut(id: 0, name: "Classic"),
    Donut(id: 1, name: "Strawberry"),
    Donut(id: 2, name: "Matcha"),
]

struct Order {
    let donut: Donut
    let quantity: Int
}

struct Menu {
    var items: [Donut] = donuts
    var orders: [Order] = {
        (0..<4).map { index in
            Order(donut: donuts[index % donuts.count], quantity: index + limit)
        }
    }()
    var title: String = greeting + "!"
}

@MainActor
final class Truck {
    var stock: [String] = donuts.map(\.name)
    let capacity: Int = limit * 10
}

let greeting = "Menu"
let limit = 2

let menu = Menu()
print(menu.items.map(\.name), menu.title)
print(menu.orders.map { "\($0.donut.name) x\($0.quantity)" })
let truck = Truck()
print(truck.stock, truck.capacity)
