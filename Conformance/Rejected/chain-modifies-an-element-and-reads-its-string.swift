struct S { var values: [Int]? = [1, 2]; var name = "abc" }
func run() {
    var xs = [S()]
    xs[0].values?[0] = xs[0].name.count
    print(xs[0].values ?? [])
}
run()
