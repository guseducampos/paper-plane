func note(_ name: String) -> Int {
    print(name)
    return 1
}
func call(a: Int = note("a"), b: Int, c: Int = note("c")) -> Int {
    return a + b + c
}
struct Pair {
    var first = note("first")
    var second: Int
    var third = note("third")
}
print(call(b: note("b")))
let pair = Pair(second: note("second"))
print(pair.first + pair.second + pair.third)
