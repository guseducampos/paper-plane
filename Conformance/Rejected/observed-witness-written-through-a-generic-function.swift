protocol Counter {
    var count: Int { get set }
}

struct Clicks: Counter {
    var count = 0 {
        didSet { print("count", oldValue, count) }
    }
}

func bumped<T: Counter>(_ counter: T) -> T {
    var copy = counter
    copy.count += 1
    return copy
}

print(bumped(Clicks()).count)
