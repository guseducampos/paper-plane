struct S { var values: [Int]? = [1, 2]; var n = 5 }
func run() {
    var s = S()
    func show() { print(s.n) }
    s.values?[0] = s.n
    show()
    print(s.values ?? [])
}
run()
