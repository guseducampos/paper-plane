func factorial(_ n: Int) -> Int {
    if n <= 1 {
        return 1
    }
    return n * factorial(n - 1)
}
for n in [5, 10, 20, 21] {
    print("factorial", n, "=", factorial(n))
}
print("unreachable")
