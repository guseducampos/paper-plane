func outer(_ start: Int) -> Int {
    var total = start
    func add(_ amount: Int) {
        total += amount
    }
    func double() {
        total *= 2
    }
    add(3)
    double()
    add(1)
    return total
}
print(outer(1))
print(outer(10))
func makeAccumulator() -> (Int) -> Int {
    var sum = 0
    func accumulate(_ value: Int) -> Int {
        sum += value
        return sum
    }
    return accumulate
}
let first = makeAccumulator()
let second = makeAccumulator()
print(first(5), first(5), second(100), first(1), second(1))
func localRecursion(_ n: Int) -> Int {
    func helper(_ k: Int, _ acc: Int) -> Int {
        if k == 0 {
            return acc
        }
        return helper(k - 1, acc + k)
    }
    return helper(n, 0)
}
print(localRecursion(10))
func nestedTwice() -> Int {
    func level1() -> Int {
        func level2() -> Int {
            return 7
        }
        return level2() * 2
    }
    return level1() + 1
}
print(nestedTwice())
