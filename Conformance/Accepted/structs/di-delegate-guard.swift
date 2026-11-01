struct S {
    var n: Int
    init(n: Int) { self.n = n }
    init(flag: Bool) {
        guard flag else {
            self.init(n: 1)
            return
        }
        self.init(n: 2)
    }
}
print(S(flag: true).n)
print(S(flag: false).n)
