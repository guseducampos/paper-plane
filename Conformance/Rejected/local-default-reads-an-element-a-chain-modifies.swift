struct S { var values: [Int]? = [1, 2]; var name = "abc" }
func run() {
    var xs = [S()]
    func g(_ a: Int = xs[0].name.count) -> Int { a }
    xs[0].values?[0] = g()
    print(xs[0].values ?? [])
}
run()
