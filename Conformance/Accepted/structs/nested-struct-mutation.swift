struct Inner {
    var count: Int
    var tags: [String]
}
struct Middle {
    var inner: Inner
    var scale: Double
}
struct Outer {
    var middle: Middle
    var name: String
}
var outer = Outer(middle: Middle(inner: Inner(count: 1, tags: ["a"]), scale: 1.5), name: "o")
outer.middle.inner.count += 1
outer.middle.inner.count *= 10
outer.middle.inner.tags.append("b")
outer.middle.scale += 1
outer.name += "!"
print(outer.middle.inner.count, outer.middle.inner.tags, outer.middle.scale, outer.name)
outer.middle.inner = Inner(count: 7, tags: [])
print(outer.middle.inner.count, outer.middle.inner.tags.count)
outer.middle.inner.tags.append("x")
outer.middle.inner.tags[0] = "y"
print(outer.middle.inner.tags)
var items = [Outer(middle: Middle(inner: Inner(count: 0, tags: []), scale: 1), name: "first"), outer]
items[1].middle.inner.count += 1
items[0].middle.inner.tags.append("z")
items[0].middle.inner.tags.append("w")
items[0].name = "renamed"
print(items[0].middle.inner.count, items[0].middle.inner.tags, items[0].name)
print(items[1].middle.inner.count, items[1].middle.inner.tags, items[1].name)
print(outer.middle.inner.count)
