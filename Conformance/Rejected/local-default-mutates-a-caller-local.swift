struct Counter { var n = 1; mutating func bump() -> Int { n += 10; return n } }
func run() {
    var c = Counter()
    func g(_ a: Int = c.bump()) -> Int { a }
    print(c.n + g())
}
run()
