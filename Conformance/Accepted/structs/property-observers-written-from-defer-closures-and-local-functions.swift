struct Counter {
    var count = 0 {
        didSet { print("didSet", oldValue, count) }
    }
    init(start: Int) {
        defer { count = start }
        print("init body")
    }
}
struct Clamp {
    var value = 0 {
        didSet {
            defer { if value > 10 { value = 10 } }
            print("clamp", oldValue, value)
        }
    }
}
struct Looped {
    var total = 0 {
        didSet {
            print("total", oldValue, total)
            if total > 100 {
                for _ in 0..<1 {
                    defer { if total > 100 { total = 100 } }
                }
            }
        }
    }
}
final class Inner {
    var value = 0 {
        didSet {
            print("inner", oldValue, value)
            if value > 50 {
                { value = 50 }()
            }
            if value > 40 {
                func lower() { value = 40 }
                lower()
            }
            if value == 30 {
                bump(&value)
            }
        }
    }
}
func bump(_ number: inout Int) {
    number += 1
}
let counter = Counter(start: 5)
print(counter.count)
var clamp = Clamp()
clamp.value = 20
print(clamp.value)
var looped = Looped()
looped.total = 500
print(looped.total)
let inner = Inner()
inner.value = 60
print(inner.value)
inner.value = 45
print(inner.value)
inner.value = 30
print(inner.value)
