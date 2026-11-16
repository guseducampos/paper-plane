final class Counter {
    var count = 0 {
        willSet {
            print("changing to \(newValue)")
        }
    }
}

let counter = Counter()
counter.count = 1
