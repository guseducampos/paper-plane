struct Counter { var n = 1; mutating func bump() -> Int { n += 10; return n } }
var c = Counter()
if c.n > 0 {
    func g(_ a: Int = c.bump()) -> Int { a }
    print(c.n + g())
}
