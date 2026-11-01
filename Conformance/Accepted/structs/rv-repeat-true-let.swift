struct S {
    let a: Int
    init() {
        var i = 0
        repeat {
            i += 1
            if i > 2 {
                a = i
                break
            }
        } while true
    }
}
print(S().a)
