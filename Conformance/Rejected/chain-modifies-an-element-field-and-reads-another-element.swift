struct S { var values: [Int]? = [1, 2]; var n = 5 }
func run() {
    var xs = [S(), S()]
    xs[0].values?[0] = xs[1].n
    print(xs[0].values ?? [])
}
run()
