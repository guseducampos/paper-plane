struct S {
    let a: Int
    init(a: Int) {
        self.a = a
    }
    init(o: S) {
        a = 1
        self = o
    }
}
print(S(o: S(a: 2)).a)
