struct S {
    var n: Int
    init(n: Int) { self.n = n }
    init() {
        n = 2
        self.init(n: 1)
    }
}
print(S().n)
