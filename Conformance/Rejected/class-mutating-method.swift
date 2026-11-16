final class Counter {
    var count = 0

    mutating func increment() {
        count += 1
    }
}

print(Counter().count)
