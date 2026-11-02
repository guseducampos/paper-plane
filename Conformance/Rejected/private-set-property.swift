struct Counter {
    private(set) var value = 0
    mutating func bump() { value += 1 }
}
var counter = Counter()
counter.bump()
print(counter.value)
