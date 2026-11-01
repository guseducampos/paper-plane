func test() {
    var o: [Int]? = [1, 2]
    func f() -> Int {
        o = [5, 6]
        return 0
    }
    print(o![f()])
}
test()
