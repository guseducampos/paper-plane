struct S {
    let x: Int
    init(n: Int) {
        for i in 0..<n {
            if i == 1 {
                x = i
                return
            }
        }
        x = 9
    }
}
print(S(n: 3).x)
print(S(n: 1).x)
