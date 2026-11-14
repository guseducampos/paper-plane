struct Point {
    let x: Int
}

extension Point {
    @available(*, unavailable) var doubled: Int { x * 2 }
}
print(Point(x: 2).doubled)
