struct Point: Comparable {
    let x: Int

    static func < (lhs: Point, rhs: Point) -> Bool {
        lhs.x < rhs.x
    }
}
print(min(Point(x: 3), Point(x: 1), Point(x: 2)).x)
