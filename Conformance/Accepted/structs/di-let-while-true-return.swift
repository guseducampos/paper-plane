struct S {
    let x: Int
    init() {
        while true {
            x = 1
            return
        }
    }
}
print(S().x)
