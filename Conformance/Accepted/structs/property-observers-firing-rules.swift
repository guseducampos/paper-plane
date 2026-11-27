struct Counter {
    var count: Int = 0 {
        willSet {
            print("willSet count", count, "->", newValue)
        }
        didSet {
            print("didSet count", oldValue, "->", count)
        }
    }
    var label = "start" {
        willSet(next) {
            print("label will become", next, "from", label)
        }
        didSet(previous) {
            print("label was", previous, "now", label)
        }
    }
    var total = 0 {
        didSet {
            print("total is", total)
        }
    }

    init() {
        count = 5
        label = "set in init"
        total = 1
    }

    init(count: Int) {
        self.count = count
        bump()
    }

    mutating func bump() {
        count += 1
    }
}

struct Plain {
    var value = 1 {
        didSet { print("plain didSet", oldValue, value) }
    }
    var name: String
}

print("default init")
var counter = Counter()
print("after init", counter.count, counter.label, counter.total)
print("init calling a method")
let other = Counter(count: 10)
print("other", other.count)
print("assign")
counter.count = 7
print("same value")
counter.count = 7
print("label")
counter.label = "changed"
print("simple didSet")
counter.total = 3
counter.total += 2
print("memberwise")
var plain = Plain(value: 4, name: "p")
plain.value = 9
print("copies")
var copy = plain
copy.value = 12
print(plain.value, copy.value)
