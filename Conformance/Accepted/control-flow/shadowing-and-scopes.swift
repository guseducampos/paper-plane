let value = 1
print(value)
func shadow() {
    let value = 10
    if value > 0 {
        let value = value * 2
        print(value)
        if value > 0 {
            let value = "inner \(value)"
            print(value)
        }
        print(value)
    }
    print(value)
}
shadow()
print(value)
func loops() {
    let i = 100
    for i in 0..<2 {
        let i = i * 10
        print(i)
    }
    print(i)
    var total = 0
    for total2 in 1...3 {
        total += total2
    }
    print(total)
}
loops()
func parameterShadow(_ n: Int) -> Int {
    var n = n
    n += 1
    return n
}
print(parameterShadow(5))
func optionalShadow(_ x: Int?) -> Int {
    if let x = x {
        return x + 1
    }
    return -1
}
print(optionalShadow(4), optionalShadow(nil))
