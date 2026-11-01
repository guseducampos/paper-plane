func total(upTo limit: Int) -> Int {
    var sum = 0
    var steps = 0
    func walk(_ n: Int) {
        steps += 1
        sum += n
        if n < limit {
            walk(n + 1)
        }
    }
    walk(1)
    return sum + steps
}
var result = 0
for _ in 0..<2000 {
    result += total(upTo: 3)
}
print(result)
func makeWalker() -> (Int) -> Int {
    let base = 10
    func step(_ n: Int) -> Int {
        return n == 0 ? base : step(n - 1) + 1
    }
    return step
}
print(makeWalker()(4))
