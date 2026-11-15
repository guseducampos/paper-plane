struct Point: Equatable {
    var x: Int
    var y: Int
}

struct Segment: Hashable {
    var start: Point2
    var end: Point2
    var label: String?
}

struct Point2: Hashable {
    let x: Double
    let y: Double
}

enum Shape: Equatable {
    case circle(radius: Double)
    case rectangle(Point, Point)
    case empty
    case labeled(String, Shape2)
}

enum Shape2: Hashable {
    case dot
    case line(Int)
}

struct Empty: Equatable {}

struct Wrapper: Equatable {
    var points: [Point]
    var shape: Shape?
    var kind: Shape2
    var flags: [Bool]
    var names: [[String]]
}

let a = Point(x: 1, y: 2)
let b = Point(x: 1, y: 2)
let c = Point(x: 2, y: 1)
print(a == b, a != b, a == c, a != c)
print(Empty() == Empty(), Empty() != Empty())
let zero = 0.0
let nan = zero / zero
let s1 = Segment(start: Point2(x: 0, y: 0), end: Point2(x: 1, y: nan), label: nil)
print(s1 == s1, s1 != s1)
let s2 = Segment(start: Point2(x: -0.0, y: 0), end: Point2(x: 1, y: 2), label: "x")
let s3 = Segment(start: Point2(x: 0.0, y: 0), end: Point2(x: 1, y: 2), label: "x")
print(s2 == s3, s2 == Segment(start: Point2(x: 0, y: 0), end: Point2(x: 1, y: 2), label: nil))
let shapes: [Shape] = [.circle(radius: 1), .rectangle(a, c), .empty, .labeled("a", .line(3)), .labeled("a", .dot)]
for first in shapes {
    var row: [Bool] = []
    for second in shapes {
        row.append(first == second)
    }
    print(row)
}
print(Shape.circle(radius: nan) == .circle(radius: nan), Shape.labeled("a", .line(3)) == .labeled("a", .line(3)))
print(Shape.rectangle(a, b) == .rectangle(b, a), Shape.rectangle(a, c) == .rectangle(c, a))
let w1 = Wrapper(points: [a, c], shape: .empty, kind: .line(1), flags: [true], names: [["a"], []])
var w2 = w1
print(w1 == w2)
w2.names[1].append("b")
print(w1 == w2, w1 != w2)
w2 = w1
w2.shape = nil
print(w1 == w2)
w2 = w1
w2.points.append(a)
print(w1 == w2)
w2 = w1
w2.kind = .line(2)
print(w1 == w2)
