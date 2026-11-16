enum Failure: Error {
    case broken
}

struct Counter {
    var count = 0

    mutating func bump(by amount: Int) {
        count += amount
    }
}

func amount() throws -> Int {
    throw Failure.broken
}

var counter: Counter? = Counter()
do {
    try counter?.bump(by: amount())
} catch {
    print("caught")
}
print(counter?.count ?? -1)
