protocol Pricing {
    var label: String { get }
    func price(for quantity: Int) -> Int
}

struct Flat: Pricing {
    let amount: Int
    var label: String { "flat" }
    func price(for quantity: Int) -> Int { amount }
}

struct PerItem: Pricing {
    let each: Int
    var label: String { "per item" }
    func price(for quantity: Int) -> Int { each * quantity }
}

final class Tiered: Pricing {
    let tiers: [Int]
    init(tiers: [Int]) { self.tiers = tiers }
    var label: String { "tiered" }
    func price(for quantity: Int) -> Int { quantity < tiers.count ? tiers[quantity] : 0 }
}

struct Order {
    let quantity: Int
    let pricing: any Pricing
    var backup: (any Pricing)?

    var total: Int { pricing.price(for: quantity) }
}

func cheapest(_ options: [any Pricing], quantity: Int) -> any Pricing {
    var best = options[0]
    for option in options where option.price(for: quantity) < best.price(for: quantity) {
        best = option
    }
    return best
}

func make(_ kind: Int) -> any Pricing {
    kind == 0 ? Flat(amount: 10) : PerItem(each: 3)
}

var order = Order(quantity: 4, pricing: Flat(amount: 10), backup: nil)
print(order.total, order.backup?.label ?? "no backup")
order.backup = PerItem(each: 2)
print(order.backup?.label ?? "no backup", order.backup?.price(for: 4) ?? 0)
let options: [any Pricing] = [Flat(amount: 10), PerItem(each: 3), Tiered(tiers: [5, 6, 7, 8, 9])]
print(cheapest(options, quantity: 2).label, cheapest(options, quantity: 4).label)
print(make(0).label, make(1).price(for: 5))
