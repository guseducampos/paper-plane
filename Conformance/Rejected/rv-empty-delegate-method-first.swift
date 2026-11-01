struct E {
    init(a: Int) {
    }
    func m() {
    }
    init() {
        m()
        self.init(a: 1)
    }
}
let e = E()
print("x")
