struct Counter {
    var count: Int
}
struct Holder {
    var counter: Counter
    var label: String
}
struct Pair {
    var a: Int
    var b: Holder
}
var items = [Pair(a: 0, b: Holder(counter: Counter(count: 0), label: "zero")),
             Pair(a: 1, b: Holder(counter: Counter(count: 10), label: "one")),
             Pair(a: 2, b: Holder(counter: Counter(count: 20), label: "two"))]
let snapshot = items
items[1].b.counter.count += 1
items[1].b.label += "!"
items[2].a = 99
print(items[1].b.counter.count, items[1].b.label, items[2].a)
print(snapshot[1].b.counter.count, snapshot[1].b.label, snapshot[2].a)
var alias = items
alias[1].b.counter.count = -5
print(items[1].b.counter.count, alias[1].b.counter.count)
var extracted = items[0]
extracted.b.counter.count = 500
print(items[0].b.counter.count, extracted.b.counter.count)
items[0] = extracted
extracted.b.counter.count = 600
print(items[0].b.counter.count, extracted.b.counter.count)
var holder = items[2].b
holder.counter.count += 1
print(items[2].b.counter.count, holder.counter.count)
items[2].b = holder
holder.counter.count += 1
print(items[2].b.counter.count, holder.counter.count)
