struct S {
    let a: Int
    init() {
        a = 1
        a += 1
    }
}
print(S().a)
