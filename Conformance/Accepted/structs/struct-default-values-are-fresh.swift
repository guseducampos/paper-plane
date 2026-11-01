struct Inner {
    var values: [Int] = []
    var total = 0
}
struct Outer {
    var inner = Inner()
    var label = "outer"
    var counts: [Int] = [1, 2]
}
var a = Outer()
var b = Outer()
a.inner.values.append(1)
a.inner.total += 5
a.counts.append(3)
b.label = "other"
print(a.inner.values, a.inner.total, a.counts, a.label)
print(b.inner.values, b.inner.total, b.counts, b.label)
let c = Outer(inner: Inner(values: [9], total: 9))
print(c.inner.values, c.inner.total, c.counts, c.label)
let d = Outer()
print(d.inner.values.count, d.counts.count)
