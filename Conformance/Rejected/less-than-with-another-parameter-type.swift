struct Point: Comparable {
    let x: Int

    static func < (lhs: Point, rhs: Int) -> Bool {
        lhs.x < rhs
    }
}
print(Point(x: 1) == Point(x: 2))
