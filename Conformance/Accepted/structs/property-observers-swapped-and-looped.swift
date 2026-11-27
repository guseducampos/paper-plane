struct Pair {
    var first = 1 {
        didSet { print("first", oldValue, first) }
    }
    var second = 2 {
        willSet { print("second will", newValue) }
    }
    var values: [Int] = [] {
        didSet { if values.count % 1000 == 0 { print("values", values.count) } }
    }
}

func run() {
    var pair = Pair()
    var other = Pair()
    swap(&pair.first, &other.second)
    print(pair.first, other.second)
    for index in 0..<3000 {
        pair.values.append(index)
    }
    var copies: [Pair] = [Pair(), Pair()]
    for index in copies.indices {
        copies[index].first += index
    }
    defer { print("deferred", pair.first) }
    do {
        defer { pair.first = 40 }
        pair.first = 30
    }
    var index = 0
    while index < 2 {
        pair.second = index
        index += 1
    }
}

run()
