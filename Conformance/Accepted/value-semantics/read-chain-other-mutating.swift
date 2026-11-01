struct P {
    var x: Int
    func sum(_ y: Int) -> Int { x + y }
}
struct C {
    var n = 0
    mutating func add(_ v: Int) -> Int {
        n += v
        return n
    }
}
func test() {
    var o: P? = P(x: 1)
    var c = C()
    let r = { o?.x ?? 0 }
    print(o?.sum(c.add(r())) ?? 0)
    o = nil
}
test()
