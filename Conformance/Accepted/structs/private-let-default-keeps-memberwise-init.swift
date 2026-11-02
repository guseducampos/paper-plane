struct Point {
    private let scale = 2
    var y: Int
    var scaled: Int { y * scale }
}
print(Point(y: 3).scaled)
