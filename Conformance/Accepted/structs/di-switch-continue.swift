struct S {
    var x: Int
    init() {
        var total = 0
        for i in 0..<3 {
            switch i {
            case 0:
                continue
            default:
                x = i
            }
            total += x
        }
        x = total
    }
}
print(S().x)
