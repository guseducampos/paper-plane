struct Counter {
    var value = 0

    mutating func bump() {
        value += 1
    }

    mutating func run() {
        let f = bump
        f()
    }
}

var counter = Counter()
counter.run()
