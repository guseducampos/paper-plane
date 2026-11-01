struct S {
    var a: Int
    init(a: Int) {
        self.a = a
    }
    init() {
        self.init(a: 1)
        self = S(a: 2)
    }
}
print(S().a)
