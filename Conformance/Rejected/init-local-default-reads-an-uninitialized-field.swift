struct S {
    var a: String
    var b: Int
    init() {
        func g(_ v: Int = a.count) -> Int { v }
        b = g()
        a = "x"
    }
}
print(S().b)
