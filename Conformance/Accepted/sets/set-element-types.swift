import SwiftUI

enum Mood: String, CaseIterable {
    case happy, calm, tired
}

enum Shape: Hashable {
    case circle(radius: Int)
    case square(side: Int)
}

struct Point: Hashable {
    let x: Int
    let y: Int
}

var moods: Set<Mood> = [.happy]
moods.insert(.tired)
moods.insert(.happy)
print(moods.count, moods.contains(.calm), Mood.allCases.filter { moods.contains($0) }.map(\.rawValue))

let points: Set<Point> = [Point(x: 1, y: 2), Point(x: 1, y: 2), Point(x: 2, y: 1)]
print(points.count, points.contains(Point(x: 2, y: 1)), points.contains(Point(x: 3, y: 3)))
print(points.map { $0.x * 10 + $0.y }.sorted())

let shapes = Set([Shape.circle(radius: 1), .square(side: 2), .circle(radius: 1)])
print(shapes.count, shapes.contains(.square(side: 2)))

let flags: Set<Bool> = [true, false, true]
print(flags.count)

let id = UUID()
var ids: Set<UUID> = [id, id, UUID()]
print(ids.count, ids.contains(id))
ids.remove(id)
print(ids.count, ids.contains(id))

let words = Set(["b", "a", "c", "a"])
print(words.sorted(), words.sorted(by: >))
