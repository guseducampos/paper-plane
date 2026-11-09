struct Counter {
    var n = 0

    mutating func next() -> Int {
        n += 1
        return n
    }
}

func check() {
    var counter = Counter()
    if case counter.next() = counter.n {
        print("match")
    } else {
        print("no match")
    }
    print(counter.n)
}

check()
