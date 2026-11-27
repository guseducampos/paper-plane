struct Counts {
    var counts: [String: Int] = [:] {
        didSet { print(counts.count) }
    }
}

var value = Counts()
value.counts["a", default: 0] += 1
