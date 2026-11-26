protocol Counter {
    var count: Int { get set }
}

extension Counter {
    mutating func reset() {
        count = 0
    }
}

struct Clicks: Counter {
    var count = 3
}

var clicks = Clicks()
clicks.reset()
print(clicks.count)
