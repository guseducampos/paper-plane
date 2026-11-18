func repeated<T>(_ value: T, times: Int = 2) -> [T] {
    var result: [T] = []
    for _ in 0..<times {
        result.append(value)
    }
    return result
}

func tag<T>(_ value: T, prefix: String = "n") -> String {
    prefix + "\(value)"
}

struct Labeler {
    var suffix: String

    func label<T>(_ value: T, separator: String = ":") -> String {
        "\(value)\(separator)\(suffix)"
    }
}

struct Bag<Item> {
    var items: [Item]
    var name: String

    init(_ items: [Item], name: String = "bag") {
        self.items = items
        self.name = name
    }

    func describe(prefix: String = "has") -> String {
        "\(name) \(prefix) \(items.count)"
    }
}

print(repeated("z"))
print(repeated(4, times: 3))
print(tag(1))
print(tag("x", prefix: "s"))
print(Labeler(suffix: "end").label(7))
print(Labeler(suffix: "end").label("v", separator: "-"))
print(Bag<Int>([1, 2, 3]).describe())
print(Bag<String>(["a"], name: "box").describe(prefix: "holds"))
