protocol Counter {
    var count: Int { get set }
}

struct Clicks: Counter {
    var count = 3
}

var counter: any Counter = Clicks()
counter.count = 5
print(counter.count)
