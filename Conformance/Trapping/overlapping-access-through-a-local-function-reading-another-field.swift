struct S { var values: [Int]? = [1, 2]; var n = 5 }
func run() {
    var s = S()
    func show() -> Int { s.n }
    print("before")
    s.values?[0] = show()
    print(s.values ?? [])
}
run()
