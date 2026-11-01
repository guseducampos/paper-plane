struct S {
    var x: Int
    init(c: Bool, k: Int) {
        switch k {
        case 0:
            if c {
                break
            }
            x = 1
        default:
            x = 2
        }
    }
}
print(S(c: true, k: 0).x)
