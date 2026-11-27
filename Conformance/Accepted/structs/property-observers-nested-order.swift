struct Inner {
    var value = 0 {
        willSet { print("inner willSet", value, newValue) }
        didSet { print("inner didSet", oldValue, value) }
    }
    var other = 0
}

struct Middle {
    var inner = Inner() {
        willSet { print("middle willSet", inner.value, newValue.value) }
        didSet { print("middle didSet", oldValue.value, inner.value) }
    }
    var list: [Inner] = [Inner(), Inner()] {
        didSet { print("list didSet", oldValue.map(\.value), list.map(\.value)) }
    }

    init() {
        inner.value = 1
        print("init done", inner.value)
    }
}

final class Holder {
    var middle = Middle() {
        didSet { print("holder didSet", oldValue.inner.value, middle.inner.value) }
    }
}

func rename(_ inner: inout Inner) {
    inner.value = 9
    print("renamed")
}

var middle = Middle()
print("nested")
middle.inner.value = 2
print("unobserved inner field")
middle.inner.other = 3
print("array element")
middle.list[1].value = 4
print("inout")
rename(&middle.inner)
let holder = Holder()
print("through a class")
holder.middle.inner.value = 5
holder.middle.list[0].value = 6
print(holder.middle.inner.value, holder.middle.list.map(\.value))
