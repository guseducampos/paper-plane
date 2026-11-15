struct Point: Equatable {
    var x: Int
    private static func == (lhs: Point, rhs: Point) -> Bool { lhs.x == rhs.x }
}

print(Point(x: 1) == Point(x: 1))
