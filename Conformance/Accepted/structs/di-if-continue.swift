struct S {
    var x: Int
    init() {
        var total = 0
        for i in 0..<3 {
            if i == 0 {
                x = 1
            } else {
                continue
            }
            total += x
        }
        x = total
    }
}
print(S().x)
