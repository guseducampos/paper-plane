final class Counter {
    var value = 0 {
        didSet {
            print("value didSet", oldValue, value)
            guard value > 100 else { return }
            [1].forEach { _ in value = 50 }
            let reset = { self.value = 60 }
            if value > 1000 { reset() }
        }
    }
    var log: [String] = []
}

let counter = Counter()
counter.value = 5
counter.value = 500
print(counter.value)
counter.value = 5000
print(counter.value)
let change = { counter.value += 1 }
change()
print(counter.value)
