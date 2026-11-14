struct Early {
    static let first: Int? = second
    static let second = 2
}
print(Early.second)
if let first = Early.first { print(first) }

struct Counter {
    var value = 2
    static let maybe: Int? = Counter().value
}
print(Counter().value)
if let maybe = Counter.maybe { print(maybe) }

struct Limits { static let top = 2 }
func capped(_ value: Int? = Limits.top) -> Int? { value }
print(Limits.top)
if let value = capped() { print(value) }
