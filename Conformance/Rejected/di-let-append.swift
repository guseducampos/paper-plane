struct S {
    let a: [Int]
    init() {
        a = []
        a.append(1)
    }
}
print(S().a)
