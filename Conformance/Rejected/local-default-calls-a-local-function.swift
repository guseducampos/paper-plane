func run() {
    var x = 5
    func h() -> Int { x }
    func g(_ a: Int = h()) -> Int { a }
    x = 7
    print(g())
}
run()
