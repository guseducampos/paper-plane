func g(_ s: String) -> Int {
    print(s)
    return 1
}
struct S {
    var a = g("a")
    let b = g("b")
    var c = g("c")
}
print(S().a)
print(S(c: 2).c)
print(S(a: g("x")).b)
