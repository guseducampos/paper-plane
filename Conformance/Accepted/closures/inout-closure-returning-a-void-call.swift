struct Counter {
    var value = 0
    mutating func bump() {
        value += 1
    }
}
var counter = Counter()
let change: (inout Counter) -> Void = { c in return c.bump() }
change(&counter)
change(&counter)
print(counter.value)
let twice: (inout Counter) -> Void = { c in
    c.bump()
    return c.bump()
}
twice(&counter)
print(counter.value)
