struct S {
    var x: Int
    init() {
        repeat {
            x = 1
        } while false
    }
}
print(S().x)
