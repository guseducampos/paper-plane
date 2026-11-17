struct Counter<T> {
    var value: T

    mutating func reset() {
        value = 0
    }
}

var counter: Counter<Int> = Counter(value: 3)
counter.reset()
print(counter.value)
