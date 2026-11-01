struct S {
    let a: Int
    init(c: Bool, k: Int) {
        switch k {
        case 0:
            if c {
                a = 1
                break
            }
            a = 2
        default:
            a = 3
        }
    }
}
print(S(c: true, k: 0).a)
print(S(c: false, k: 0).a)
print(S(c: false, k: 1).a)
