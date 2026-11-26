extension Int {
    func atLeast(_ other: Int) -> Int {
        max(self, other)
    }
}
print(3.atLeast(5))
