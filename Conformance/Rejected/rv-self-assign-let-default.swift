struct S {
    let a = 1
    var b: Int
    init(b: Int) {
        self.b = b
    }
    init(o: S) {
        self = o
    }
}
print(S(o: S(b: 2)).a)
