struct S {
    var x: Int
    init() {
        repeat {
            x = 1
        } while x < 0
    }
}
print(S().x)
