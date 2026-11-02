func fibonacci(_ n: Int) -> Int {
    n < 2 ? n : fibonacci(n - 1) + fibonacci(n - 2)
}
var total = 0
for i in 0..<100000000 {
    total = (total + i * 3) % 1000003
}
print(total)
print(fibonacci(35))
