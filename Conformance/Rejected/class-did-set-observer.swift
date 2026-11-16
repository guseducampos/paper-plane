final class Counter {
    var count = 0 {
        didSet {
            print("changed to \(count)")
        }
    }
}

let counter = Counter()
counter.count = 1
