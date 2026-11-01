struct Point {
    var x: Int
    var y: Int

    func moved(dx: Int, dy: Int) -> Point {
        return Point(x: x + dx, y: y + dy)
    }

    func withX(_ newX: Int) -> Point {
        var copy = self
        copy.x = newX
        return copy
    }

    func scaled(by factor: Int) -> Point {
        Point(x: x * factor, y: y * factor)
    }

    func manhattanDistance(to other: Point) -> Int {
        return abs(x - other.x) + abs(y - other.y)
    }
}
let origin = Point(x: 0, y: 0)
let a = origin.moved(dx: 3, dy: 4)
let b = a.withX(-3)
let c = b.scaled(by: 2).moved(dx: 1, dy: 1)
print(origin.x, origin.y)
print(a.x, a.y)
print(b.x, b.y)
print(c.x, c.y)
print(a.manhattanDistance(to: origin), a.manhattanDistance(to: b), c.manhattanDistance(to: c))
print(origin.moved(dx: 1, dy: 1).moved(dx: 1, dy: 1).scaled(by: 5).x)
