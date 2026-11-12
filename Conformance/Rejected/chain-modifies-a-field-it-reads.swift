struct S {
    var values: [Int]? = [1, 2]
    var n = 5
}
func run() {
    var s = S()
    s.values?[0] = s.values!.count
    print(s.values ?? [])
}
run()
