enum Direction: String, CaseIterable {
    case north, east, south, west

    static let all: [Self] = [.north, .east, .south, .west]

    func next() -> Self {
        switch self {
        case .north: .east
        case .east: .south
        case .south: .west
        case .west: .north
        }
    }

    static func from(_ text: String) -> Self? {
        Self(rawValue: text)
    }
}

struct Counter {
    var value: Int

    func adding(_ amount: Int) -> Self {
        Self(value: value + amount)
    }

    static var zero: Self { Self(value: 0) }

    func pair() -> [Self] {
        let copy: Self = self
        return [copy, adding(1)]
    }
}

print(Direction.all.map { $0.next().rawValue })
print(Direction.from("south")?.next().rawValue ?? "none", Direction.from("up") == nil)
print(Counter.zero.adding(3).value, Counter(value: 1).pair().map { $0.value })
