func base() -> [Int] {
    print("base")
    return [1, 2]
}

func seed() -> Int {
    print("seed")
    return 10
}

func show(_ values: [Int] = [1, 2].map { $0 * 2 }) {
    print(values)
}

func double(_ value: Int) -> Int {
    value * 2
}

func run() {
    let numbers = [3, 1, 4, 1, 5, 9, 2, 6]
    print(numbers.map { $0 * 10 })
    print(numbers.map(double))
    print(numbers.map { "n\($0)" })
    print(numbers.filter { $0 > 3 })
    print(numbers.filter { $0 > 3 }.map { $0 + 1 })
    print(numbers.reduce(0) { $0 + $1 })
    print(numbers.reduce("") { partial, value in partial + "\(value)" })
    print(numbers.contains { $0 == 9 }, numbers.contains(where: { $0 > 100 }))
    print(numbers.first { $0 > 4 } ?? -1, numbers.first(where: { $0 > 100 }) ?? -1)
    print(numbers.allSatisfy { $0 > 0 }, numbers.allSatisfy { $0 > 1 })

    var calls: [Int] = []
    _ = numbers.contains { value in
        calls.append(value)
        return value == 4
    }
    print(calls)
    calls = []
    _ = numbers.first { value in
        calls.append(value)
        return value > 4
    }
    print(calls)
    calls = []
    _ = numbers.allSatisfy { value in
        calls.append(value)
        return value < 4
    }
    print(calls)

    var list = [1, 2, 3]
    let mapped = list.map { value -> Int in
        list.append(value)
        return value * value
    }
    print(mapped, list)

    let empty: [Int] = []
    print(empty.map { $0 + 1 }, empty.filter { $0 > 0 }, empty.reduce(7) { $0 + $1 })
    print(empty.first { $0 > 0 } == nil, empty.contains { $0 > 0 }, empty.allSatisfy { $0 > 0 })

    let words = ["apple", "kiwi", "banana"]
    print(words.map { $0.count }.reduce(0) { $0 + $1 })
    print(words.filter { $0.hasPrefix("b") || $0.count < 5 })
    print([[1, 2], [3]].map { inner in inner.map { $0 * 2 } })
}

run()
print(base().reduce(seed()) { $0 + $1 })
show()
