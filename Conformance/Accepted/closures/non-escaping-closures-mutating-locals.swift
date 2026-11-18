struct Order {
    let name: String
    let amount: Int
}

func summarize(_ orders: [Order]) {
    var total = 0
    orders.forEach { total += $0.amount }
    var visited = 0
    let names = orders.map { order -> String in
        visited += 1
        return order.name.uppercased()
    }
    var skipped: [String] = []
    let large = orders.filter { order in
        if order.amount < 10 {
            skipped.append(order.name)
            return false
        }
        return true
    }
    var compared = 0
    let sorted = orders.sorted { first, second in
        compared += 1
        return first.amount > second.amount
    }
    let byInitial = orders.reduce(into: [String: Int]()) { counts, order in
        counts[String(order.name.prefix(1)), default: 0] += order.amount
    }
    print(total, visited, names)
    print(large.map(\.name), skipped)
    print(sorted.map(\.name), compared > 0)
    print(byInitial.keys.sorted(), byInitial["a"] ?? 0)
}

summarize([Order(name: "apple", amount: 12), Order(name: "avocado", amount: 4), Order(name: "pear", amount: 30)])

var first = "left"
var second = "right"
swap(&first, &second)
print(first, second)
var numbers = [1, 2, 3, 4]
numbers.swapAt(0, 3)
numbers.swapAt(1, 1)
print(numbers)
var steps = 0
for index in numbers.indices.reversed() where index > 0 {
    numbers.swapAt(index, index - 1)
    steps += 1
}
print(numbers, steps)
