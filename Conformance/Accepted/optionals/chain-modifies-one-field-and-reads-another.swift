struct S {
    var values: [Int]? = [1, 2]
    var n = 5
    mutating func push() {
        values?.append(n)
    }
}
func run() {
    var s = S()
    s.values?[0] = s.n
    print(s.values ?? [])
    s.values?.append(s.n)
    print(s.values ?? [])
    s.push()
    print(s.values ?? [])
    var v: [Int]? = [1]
    v?[0] = 9
    print(v ?? [])
}
run()
