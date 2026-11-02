struct Point {
    private func secret() -> Int { 1 }
    func total() -> Int {
        var sum = 0
        for point in [Point(), Point()] {
            sum += point.secret()
        }
        return sum
    }
}
print(Point().total())
