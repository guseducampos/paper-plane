func apply(_ value: Int, _ transform: (Int) -> Int) -> Int {
    return transform(value)
}
func combine(_ a: Int, _ b: Int, using operation: (Int, Int) -> Int) -> Int {
    return operation(a, b)
}
func repeatAction(_ times: Int, _ action: () -> Void) {
    var i = 0
    while i < times {
        action()
        i += 1
    }
}
func choose(_ flag: Bool, _ yes: () -> String, otherwise no: () -> String) -> String {
    return flag ? yes() : no()
}
print(apply(3) { $0 * 2 })
print(apply(3, { $0 + 1 }))
print(apply(10) { $0 - $0 })
print(combine(6, 7) { $0 * $1 })
print(combine(6, 7, using: { $0 - $1 }))
print(combine(2, 3) { $1 - $0 })
var count = 0
repeatAction(4) {
    count += 1
}
print(count)
print(choose(true, { "yes" }, otherwise: { "no" }))
print(choose(false, { "yes" }) { "no" })
let isPositive: (Int) -> Bool = { $0 > 0 }
print(isPositive(3), isPositive(-3))
let join: (String, String) -> String = { $0 + "-" + $1 }
print(join("a", "b"))
let describe: (Int) -> String = { "value \($0)" }
print(describe(7))
