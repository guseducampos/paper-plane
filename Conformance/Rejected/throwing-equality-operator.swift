struct Point: Equatable {
    let x: Int
    static func == (lhs: Point, rhs: Point) throws -> Bool { lhs.x == rhs.x }
}
print(Point(x: 1) == Point(x: 1))
