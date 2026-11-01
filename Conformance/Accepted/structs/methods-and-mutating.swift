struct Counter {
    var count = 0
    var history = ""

    mutating func increment() {
        count += 1
        history += "+"
    }

    mutating func add(_ amount: Int) {
        var i = 0
        while i < amount {
            increment()
            i += 1
        }
    }

    mutating func reset() {
        self = Counter()
    }

    func describe() -> String {
        return "count \(count) history \(history)"
    }

    func doubled() -> Counter {
        var copy = self
        copy.add(copy.count)
        return copy
    }

    mutating func incrementTwice() -> Int {
        increment()
        increment()
        return self.count
    }
}
var counter = Counter()
counter.increment()
counter.add(3)
print(counter.describe())
let doubled = counter.doubled()
print(doubled.describe())
print(counter.describe())
print(counter.incrementTwice())
counter.reset()
print(counter.describe())
