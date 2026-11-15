struct Point: Equatable {
    var x: Int
    var y: Int
}

func count(_ points: [Point], _ test: (Point) -> Bool) -> Int {
    var total = 0
    for point in points {
        if test(point) {
            total += 1
        }
    }
    return total
}

func count(_ names: [String], _ test: (String) -> Bool) -> Int {
    names.count
}

struct Summary {
    static let matches = count([Point(x: 0, y: 0), Point(x: 1, y: 2)]) { point in
        let same = point == Point(x: 0, y: 0)
        return same
    }
}

print(Summary.matches)
print(Point(x: 1, y: 2) == Point(x: 1, y: 2))
