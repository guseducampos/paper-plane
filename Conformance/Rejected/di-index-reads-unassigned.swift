struct S {
    var a: [Int]
    var y: Int
    init() {
        a = [1]
        a[y] = 2
        y = 0
    }
}
print(S().y)
