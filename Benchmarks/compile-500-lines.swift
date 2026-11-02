struct Item {
    var name: String
    var price: Double
    var quantity: Int
    var total: Double { price * Double(quantity) }
    mutating func restock(_ amount: Int) {
        quantity += amount
    }
}
enum Status {
    case active(score: Int)
    case archived
    var label: String {
        switch self {
        case .active(let score): return "active \(score)"
        case .archived: return "archived"
        }
    }
}
func work0(_ items: [Item], limit: Int) -> Double {
    var total = 0.0
    for item in items {
        if item.quantity > limit {
            total += item.total
        } else if item.name.hasPrefix("a") {
            total -= item.price / 2.0
        }
    }
    let adjust = { (value: Double) -> Double in value * 1.1 }
    return adjust(total)
}
func work1(_ items: [Item], limit: Int) -> Double {
    var total = 0.0
    for item in items {
        if item.quantity > limit {
            total += item.total
        } else if item.name.hasPrefix("a") {
            total -= item.price / 2.0
        }
    }
    let adjust = { (value: Double) -> Double in value * 1.2 }
    return adjust(total)
}
func work2(_ items: [Item], limit: Int) -> Double {
    var total = 0.0
    for item in items {
        if item.quantity > limit {
            total += item.total
        } else if item.name.hasPrefix("a") {
            total -= item.price / 2.0
        }
    }
    let adjust = { (value: Double) -> Double in value * 1.3 }
    return adjust(total)
}
func work3(_ items: [Item], limit: Int) -> Double {
    var total = 0.0
    for item in items {
        if item.quantity > limit {
            total += item.total
        } else if item.name.hasPrefix("a") {
            total -= item.price / 2.0
        }
    }
    let adjust = { (value: Double) -> Double in value * 1.4 }
    return adjust(total)
}
func work4(_ items: [Item], limit: Int) -> Double {
    var total = 0.0
    for item in items {
        if item.quantity > limit {
            total += item.total
        } else if item.name.hasPrefix("a") {
            total -= item.price / 2.0
        }
    }
    let adjust = { (value: Double) -> Double in value * 1.5 }
    return adjust(total)
}
func work5(_ items: [Item], limit: Int) -> Double {
    var total = 0.0
    for item in items {
        if item.quantity > limit {
            total += item.total
        } else if item.name.hasPrefix("a") {
            total -= item.price / 2.0
        }
    }
    let adjust = { (value: Double) -> Double in value * 1.6 }
    return adjust(total)
}
func work6(_ items: [Item], limit: Int) -> Double {
    var total = 0.0
    for item in items {
        if item.quantity > limit {
            total += item.total
        } else if item.name.hasPrefix("a") {
            total -= item.price / 2.0
        }
    }
    let adjust = { (value: Double) -> Double in value * 1.7 }
    return adjust(total)
}
func work7(_ items: [Item], limit: Int) -> Double {
    var total = 0.0
    for item in items {
        if item.quantity > limit {
            total += item.total
        } else if item.name.hasPrefix("a") {
            total -= item.price / 2.0
        }
    }
    let adjust = { (value: Double) -> Double in value * 1.8 }
    return adjust(total)
}
func work8(_ items: [Item], limit: Int) -> Double {
    var total = 0.0
    for item in items {
        if item.quantity > limit {
            total += item.total
        } else if item.name.hasPrefix("a") {
            total -= item.price / 2.0
        }
    }
    let adjust = { (value: Double) -> Double in value * 1.9 }
    return adjust(total)
}
func work9(_ items: [Item], limit: Int) -> Double {
    var total = 0.0
    for item in items {
        if item.quantity > limit {
            total += item.total
        } else if item.name.hasPrefix("a") {
            total -= item.price / 2.0
        }
    }
    let adjust = { (value: Double) -> Double in value * 1.10 }
    return adjust(total)
}
func work10(_ items: [Item], limit: Int) -> Double {
    var total = 0.0
    for item in items {
        if item.quantity > limit {
            total += item.total
        } else if item.name.hasPrefix("a") {
            total -= item.price / 2.0
        }
    }
    let adjust = { (value: Double) -> Double in value * 1.11 }
    return adjust(total)
}
func work11(_ items: [Item], limit: Int) -> Double {
    var total = 0.0
    for item in items {
        if item.quantity > limit {
            total += item.total
        } else if item.name.hasPrefix("a") {
            total -= item.price / 2.0
        }
    }
    let adjust = { (value: Double) -> Double in value * 1.12 }
    return adjust(total)
}
func work12(_ items: [Item], limit: Int) -> Double {
    var total = 0.0
    for item in items {
        if item.quantity > limit {
            total += item.total
        } else if item.name.hasPrefix("a") {
            total -= item.price / 2.0
        }
    }
    let adjust = { (value: Double) -> Double in value * 1.13 }
    return adjust(total)
}
func work13(_ items: [Item], limit: Int) -> Double {
    var total = 0.0
    for item in items {
        if item.quantity > limit {
            total += item.total
        } else if item.name.hasPrefix("a") {
            total -= item.price / 2.0
        }
    }
    let adjust = { (value: Double) -> Double in value * 1.14 }
    return adjust(total)
}
func work14(_ items: [Item], limit: Int) -> Double {
    var total = 0.0
    for item in items {
        if item.quantity > limit {
            total += item.total
        } else if item.name.hasPrefix("a") {
            total -= item.price / 2.0
        }
    }
    let adjust = { (value: Double) -> Double in value * 1.15 }
    return adjust(total)
}
func work15(_ items: [Item], limit: Int) -> Double {
    var total = 0.0
    for item in items {
        if item.quantity > limit {
            total += item.total
        } else if item.name.hasPrefix("a") {
            total -= item.price / 2.0
        }
    }
    let adjust = { (value: Double) -> Double in value * 1.16 }
    return adjust(total)
}
func work16(_ items: [Item], limit: Int) -> Double {
    var total = 0.0
    for item in items {
        if item.quantity > limit {
            total += item.total
        } else if item.name.hasPrefix("a") {
            total -= item.price / 2.0
        }
    }
    let adjust = { (value: Double) -> Double in value * 1.17 }
    return adjust(total)
}
func work17(_ items: [Item], limit: Int) -> Double {
    var total = 0.0
    for item in items {
        if item.quantity > limit {
            total += item.total
        } else if item.name.hasPrefix("a") {
            total -= item.price / 2.0
        }
    }
    let adjust = { (value: Double) -> Double in value * 1.18 }
    return adjust(total)
}
func work18(_ items: [Item], limit: Int) -> Double {
    var total = 0.0
    for item in items {
        if item.quantity > limit {
            total += item.total
        } else if item.name.hasPrefix("a") {
            total -= item.price / 2.0
        }
    }
    let adjust = { (value: Double) -> Double in value * 1.19 }
    return adjust(total)
}
func work19(_ items: [Item], limit: Int) -> Double {
    var total = 0.0
    for item in items {
        if item.quantity > limit {
            total += item.total
        } else if item.name.hasPrefix("a") {
            total -= item.price / 2.0
        }
    }
    let adjust = { (value: Double) -> Double in value * 1.20 }
    return adjust(total)
}
func work20(_ items: [Item], limit: Int) -> Double {
    var total = 0.0
    for item in items {
        if item.quantity > limit {
            total += item.total
        } else if item.name.hasPrefix("a") {
            total -= item.price / 2.0
        }
    }
    let adjust = { (value: Double) -> Double in value * 1.21 }
    return adjust(total)
}
func work21(_ items: [Item], limit: Int) -> Double {
    var total = 0.0
    for item in items {
        if item.quantity > limit {
            total += item.total
        } else if item.name.hasPrefix("a") {
            total -= item.price / 2.0
        }
    }
    let adjust = { (value: Double) -> Double in value * 1.22 }
    return adjust(total)
}
func work22(_ items: [Item], limit: Int) -> Double {
    var total = 0.0
    for item in items {
        if item.quantity > limit {
            total += item.total
        } else if item.name.hasPrefix("a") {
            total -= item.price / 2.0
        }
    }
    let adjust = { (value: Double) -> Double in value * 1.23 }
    return adjust(total)
}
func work23(_ items: [Item], limit: Int) -> Double {
    var total = 0.0
    for item in items {
        if item.quantity > limit {
            total += item.total
        } else if item.name.hasPrefix("a") {
            total -= item.price / 2.0
        }
    }
    let adjust = { (value: Double) -> Double in value * 1.24 }
    return adjust(total)
}
func work24(_ items: [Item], limit: Int) -> Double {
    var total = 0.0
    for item in items {
        if item.quantity > limit {
            total += item.total
        } else if item.name.hasPrefix("a") {
            total -= item.price / 2.0
        }
    }
    let adjust = { (value: Double) -> Double in value * 1.25 }
    return adjust(total)
}
func work25(_ items: [Item], limit: Int) -> Double {
    var total = 0.0
    for item in items {
        if item.quantity > limit {
            total += item.total
        } else if item.name.hasPrefix("a") {
            total -= item.price / 2.0
        }
    }
    let adjust = { (value: Double) -> Double in value * 1.26 }
    return adjust(total)
}
func work26(_ items: [Item], limit: Int) -> Double {
    var total = 0.0
    for item in items {
        if item.quantity > limit {
            total += item.total
        } else if item.name.hasPrefix("a") {
            total -= item.price / 2.0
        }
    }
    let adjust = { (value: Double) -> Double in value * 1.27 }
    return adjust(total)
}
func work27(_ items: [Item], limit: Int) -> Double {
    var total = 0.0
    for item in items {
        if item.quantity > limit {
            total += item.total
        } else if item.name.hasPrefix("a") {
            total -= item.price / 2.0
        }
    }
    let adjust = { (value: Double) -> Double in value * 1.28 }
    return adjust(total)
}
func work28(_ items: [Item], limit: Int) -> Double {
    var total = 0.0
    for item in items {
        if item.quantity > limit {
            total += item.total
        } else if item.name.hasPrefix("a") {
            total -= item.price / 2.0
        }
    }
    let adjust = { (value: Double) -> Double in value * 1.29 }
    return adjust(total)
}
func work29(_ items: [Item], limit: Int) -> Double {
    var total = 0.0
    for item in items {
        if item.quantity > limit {
            total += item.total
        } else if item.name.hasPrefix("a") {
            total -= item.price / 2.0
        }
    }
    let adjust = { (value: Double) -> Double in value * 1.30 }
    return adjust(total)
}
func work30(_ items: [Item], limit: Int) -> Double {
    var total = 0.0
    for item in items {
        if item.quantity > limit {
            total += item.total
        } else if item.name.hasPrefix("a") {
            total -= item.price / 2.0
        }
    }
    let adjust = { (value: Double) -> Double in value * 1.31 }
    return adjust(total)
}
func work31(_ items: [Item], limit: Int) -> Double {
    var total = 0.0
    for item in items {
        if item.quantity > limit {
            total += item.total
        } else if item.name.hasPrefix("a") {
            total -= item.price / 2.0
        }
    }
    let adjust = { (value: Double) -> Double in value * 1.32 }
    return adjust(total)
}
func work32(_ items: [Item], limit: Int) -> Double {
    var total = 0.0
    for item in items {
        if item.quantity > limit {
            total += item.total
        } else if item.name.hasPrefix("a") {
            total -= item.price / 2.0
        }
    }
    let adjust = { (value: Double) -> Double in value * 1.33 }
    return adjust(total)
}
func work33(_ items: [Item], limit: Int) -> Double {
    var total = 0.0
    for item in items {
        if item.quantity > limit {
            total += item.total
        } else if item.name.hasPrefix("a") {
            total -= item.price / 2.0
        }
    }
    let adjust = { (value: Double) -> Double in value * 1.34 }
    return adjust(total)
}
func work34(_ items: [Item], limit: Int) -> Double {
    var total = 0.0
    for item in items {
        if item.quantity > limit {
            total += item.total
        } else if item.name.hasPrefix("a") {
            total -= item.price / 2.0
        }
    }
    let adjust = { (value: Double) -> Double in value * 1.35 }
    return adjust(total)
}
func work35(_ items: [Item], limit: Int) -> Double {
    var total = 0.0
    for item in items {
        if item.quantity > limit {
            total += item.total
        } else if item.name.hasPrefix("a") {
            total -= item.price / 2.0
        }
    }
    let adjust = { (value: Double) -> Double in value * 1.36 }
    return adjust(total)
}
func work36(_ items: [Item], limit: Int) -> Double {
    var total = 0.0
    for item in items {
        if item.quantity > limit {
            total += item.total
        } else if item.name.hasPrefix("a") {
            total -= item.price / 2.0
        }
    }
    let adjust = { (value: Double) -> Double in value * 1.37 }
    return adjust(total)
}
func work37(_ items: [Item], limit: Int) -> Double {
    var total = 0.0
    for item in items {
        if item.quantity > limit {
            total += item.total
        } else if item.name.hasPrefix("a") {
            total -= item.price / 2.0
        }
    }
    let adjust = { (value: Double) -> Double in value * 1.38 }
    return adjust(total)
}
func work38(_ items: [Item], limit: Int) -> Double {
    var total = 0.0
    for item in items {
        if item.quantity > limit {
            total += item.total
        } else if item.name.hasPrefix("a") {
            total -= item.price / 2.0
        }
    }
    let adjust = { (value: Double) -> Double in value * 1.39 }
    return adjust(total)
}
func work39(_ items: [Item], limit: Int) -> Double {
    var total = 0.0
    for item in items {
        if item.quantity > limit {
            total += item.total
        } else if item.name.hasPrefix("a") {
            total -= item.price / 2.0
        }
    }
    let adjust = { (value: Double) -> Double in value * 1.40 }
    return adjust(total)
}
var items = [Item(name: "apple", price: 1.5, quantity: 3)]
print(work0(items, limit: 1))
