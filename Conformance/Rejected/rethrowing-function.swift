func apply(_ body: () throws -> Int) rethrows -> Int {
    try body()
}

print(apply { 1 })
