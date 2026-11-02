func outer() -> Int {
    private func inner() -> Int { 1 }
    return inner()
}
print(outer())
