struct Point {
    var x: Int
    var y: Int
}

extension Point: Equatable {}

struct Tag {
    let name: String
    let weight: Double
}

extension Tag: Hashable {}

enum Shape {
    case circle(Int)
    case square(side: Int)
    case none
}

extension Shape: Equatable {}

enum Color {
    case red, green
}

extension Color: Hashable {}

struct Labeled {
    let label: String
    let point: Point
}

extension Labeled: Equatable {
    static func == (lhs: Labeled, rhs: Labeled) -> Bool {
        lhs.label == rhs.label
    }
}

print(Point(x: 1, y: 2) == Point(x: 1, y: 2))
print(Point(x: 1, y: 2) != Point(x: 2, y: 1))
let tags: Set<Tag> = [Tag(name: "a", weight: 1), Tag(name: "a", weight: 1), Tag(name: "b", weight: 2)]
print(tags.count)
print(tags.contains(Tag(name: "b", weight: 2)))
print(Shape.circle(3) == .circle(3), Shape.circle(3) == .square(side: 3), Shape.none == .none)
var counts: [Color: Int] = [:]
counts[.red, default: 0] += 1
counts[.red, default: 0] += 1
print(counts[.red] ?? 0, counts[.green] ?? 0)
print(Labeled(label: "a", point: Point(x: 1, y: 1)) == Labeled(label: "a", point: Point(x: 9, y: 9)))
print([Point(x: 1, y: 1), Point(x: 2, y: 2)].contains(Point(x: 2, y: 2)))
print([Point(x: 1, y: 1), Point(x: 2, y: 2)].firstIndex(of: Point(x: 2, y: 2)) ?? -1)
