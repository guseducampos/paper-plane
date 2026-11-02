struct Point {
    private var x: Int
    private init(value: Int) { x = value }
    init() { self.init(value: 2) }
    func copy() -> Point { Point(value: x + 1) }
    var read: Int { x }
}
print(Point().copy().read)
