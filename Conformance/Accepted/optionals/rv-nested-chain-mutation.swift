struct Counter {
    var n = 0
    mutating func inc() -> Int {
        n += 1
        return n
    }
    mutating func bump() {
        n += 1
    }
}
struct Inner {
    var c: Counter? = Counter()
    var xs: [Int]? = []
}
struct Outer {
    var i: Inner? = Inner()
}
func local() {
    var o: Outer? = Outer()
    o?.i?.c?.bump()
    print(o!.i!.c!.n)
    let r = o?.i?.c?.inc()
    print(r ?? -1, o!.i!.c!.n)
    o?.i?.xs?.append(3)
    print(o!.i!.xs!.count)
    var p: Inner? = Inner()
    p?.c?.bump()
    print(p!.c!.n)
}
local()
var g: Inner? = Inner()
g?.c?.bump()
print(g!.c!.n)
