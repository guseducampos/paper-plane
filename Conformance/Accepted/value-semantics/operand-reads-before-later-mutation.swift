struct Counter {
    var value = 1
    var items = [1]
    mutating func bump() -> Int {
        value += 10
        return value
    }
    mutating func grow() -> Int {
        items.append(2)
        return items.count
    }
}
func run() {
    var counter = Counter()
    print(counter.value + counter.bump())
    print(counter.value * counter.bump())
    print(counter.value < counter.bump())
    print(min(counter.value, counter.bump()))
    print(counter.items.count + counter.grow())
    print(counter.items.count == counter.grow())
}
run()
