struct E {
    init(a: Int) {
    }
    init(b: Bool) {
        if b {
            self.init(a: 1)
        }
    }
}
let e = E(b: true)
print("x")
