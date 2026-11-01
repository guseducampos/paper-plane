struct S {
    var x: Int
    init() {
        while true {
            x = 1
            break
        }
    }
}
print(S().x)
