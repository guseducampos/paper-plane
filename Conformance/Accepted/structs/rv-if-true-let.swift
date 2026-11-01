struct S {
    let a: Int
    init() {
        if true {
            a = 1
        }
    }
}
print(S().a)
