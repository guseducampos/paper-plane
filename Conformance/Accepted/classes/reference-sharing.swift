final class Counter {
    var count = 0
    var label: String

    init(label: String) {
        self.label = label
    }

    func increment(by amount: Int = 1) {
        count += amount
    }

    var summary: String {
        "\(label): \(count)"
    }
}

let first = Counter(label: "first")
let alias = first
alias.increment()
first.increment(by: 2)
print(first.count, alias.count)
print(first.summary)
var other = Counter(label: "other")
print(first === alias, first === other, first !== other)
other = first
other.label = "renamed"
print(first.label, other === first)
var maybe: Counter? = nil
print(maybe === first, maybe === nil, maybe !== nil)
maybe = alias
print(maybe === first, first === maybe, maybe !== other)
let none: Counter? = nil
print(none === maybe, none === none)
