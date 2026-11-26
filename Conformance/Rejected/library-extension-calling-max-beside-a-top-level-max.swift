func max(_ a: Int, _ b: Int, _ c: Int) -> Int {
    a > b ? (a > c ? a : c) : (b > c ? b : c)
}

extension Int {
    func atLeast(_ other: Int) -> Int {
        max(self, other, 0)
    }
}
print(3.atLeast(5))
