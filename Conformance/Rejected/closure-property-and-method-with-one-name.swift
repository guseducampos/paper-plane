struct Point {
    var x: () -> Int = { 1 }
    func x(scale: Int = 2) -> Int { 10 * scale }
}
print(Point().x())
