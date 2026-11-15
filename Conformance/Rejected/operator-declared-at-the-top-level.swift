struct Point: Equatable {
    let x: Int
    let y: Int
}

func == (lhs: Point, rhs: Point) -> Bool {
    lhs.x == rhs.x
}

print(Point(x: 1, y: 2) == Point(x: 1, y: 3))
