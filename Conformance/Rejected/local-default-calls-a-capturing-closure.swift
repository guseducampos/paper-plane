func run() {
    var x = 5
    func g(_ a: Int = { x }()) -> Int { a }
    x = 7
    print(g())
}
run()
