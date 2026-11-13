struct S { var n = 3 }
func make() -> S? { S() }
func g(_ a: Int = make()?.n ?? 0) -> Int { a }
print(g())
func run() {
    func k(_ a: Int = make()?.n ?? 1) -> Int { a }
    print(k())
}
run()
