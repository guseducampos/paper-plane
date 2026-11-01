func factorial(_ n: Int) -> Int {
    if n <= 1 {
        return 1
    }
    return n * factorial(n - 1)
}
func fibonacci(_ n: Int) -> Int {
    if n < 2 {
        return n
    }
    return fibonacci(n - 1) + fibonacci(n - 2)
}
func gcd(_ a: Int, _ b: Int) -> Int {
    if b == 0 {
        return a
    }
    return gcd(b, a % b)
}
func power(_ base: Int, _ exponent: Int) -> Int {
    if exponent == 0 {
        return 1
    }
    let half = power(base, exponent / 2)
    if exponent % 2 == 0 {
        return half * half
    }
    return half * half * base
}
func isEven(_ n: Int) -> Bool {
    if n == 0 {
        return true
    }
    return isOdd(n - 1)
}
func isOdd(_ n: Int) -> Bool {
    if n == 0 {
        return false
    }
    return isEven(n - 1)
}
func hanoi(_ disks: Int) -> Int {
    if disks == 0 {
        return 0
    }
    return 2 * hanoi(disks - 1) + 1
}
func sumTo(_ n: Int) -> Int {
    return n == 0 ? 0 : n + sumTo(n - 1)
}
print(factorial(0), factorial(5), factorial(20))
print(fibonacci(0), fibonacci(1), fibonacci(15))
print(gcd(48, 18), gcd(17, 5), gcd(0, 9))
print(power(2, 10), power(3, 13), power(7, 0))
print(isEven(10), isOdd(10), isEven(7), isOdd(7))
print(hanoi(10))
print(sumTo(1000))
