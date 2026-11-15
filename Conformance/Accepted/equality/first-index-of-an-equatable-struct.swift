struct Point: Equatable {
    let x: Int
}

let points = [Point(x: 1)]
print(points.firstIndex(of: Point(x: 1)) ?? -1)
