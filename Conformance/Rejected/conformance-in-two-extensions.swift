struct Point {
    let x: Int
}

extension Point: Hashable {}
extension Point: Hashable {}
print(Point(x: 1) == Point(x: 1))
