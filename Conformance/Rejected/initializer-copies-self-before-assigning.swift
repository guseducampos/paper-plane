struct S {
    var n: Int
    init() {
        let copy = self
        n = 1
        print(copy.n)
    }
}
print(S().n)
