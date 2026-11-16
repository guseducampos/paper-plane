struct Counter {
    var value = 0

    mutating func add(_ amount: () -> Int) {
        value += amount()
    }
}

final class Board {
    var counter = Counter()
    var step = 2

    func run() {
        counter.add { step }
        print("other property", counter.value)
        counter.add { counter.value }
        print("not reached")
    }
}

print("start")
Board().run()
