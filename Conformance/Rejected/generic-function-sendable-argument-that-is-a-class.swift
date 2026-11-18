final class Counter {
    var n = 0
}

func keep<T: Sendable>(_ value: T) -> Int {
    1
}

print(keep(Counter()))
