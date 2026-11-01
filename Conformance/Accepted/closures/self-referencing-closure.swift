func run() {
    var factorial: (Int) -> Int = { _ in 0 }
    factorial = { n in n <= 1 ? 1 : n * factorial(n - 1) }
    print(factorial(5), factorial(10))
    var fibonacci: (Int) -> Int = { _ in 0 }
    fibonacci = { n in
        if n < 2 {
            return n
        }
        return fibonacci(n - 1) + fibonacci(n - 2)
    }
    print(fibonacci(12))
    var calls = 0
    var countdown: (Int) -> Void = { _ in }
    countdown = { n in
        calls += 1
        if n > 0 {
            countdown(n - 1)
        }
    }
    countdown(5)
    print(calls)
    var operation: (Int) -> Int = { $0 + 1 }
    let first = operation
    operation = { first($0) * 10 }
    print(operation(1))
    operation = { first($0) + 1000 }
    print(operation(1))
}
run()
