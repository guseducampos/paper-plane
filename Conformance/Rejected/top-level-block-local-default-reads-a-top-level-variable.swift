var x = 5
if x > 0 {
    func g(_ a: Int = x) -> Int { a }
    func h() -> Int { g() }
    print(h())
    x = 7
    print(h())
}
