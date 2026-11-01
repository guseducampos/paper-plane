struct S {
    var a: [Int]
    var y: Int
    func h() -> Int { 0 }
    init() {
        a = [1]
        a[h()] = 2
        y = 0
    }
}
print(S().y)
