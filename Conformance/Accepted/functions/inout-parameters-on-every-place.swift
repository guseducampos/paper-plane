func bump(_ value: inout Int, by amount: Int = 1) {
    value += amount
}

func appendTwice(_ values: inout [Int], _ item: Int) -> Int {
    values.append(item)
    values.append(item)
    return values.count
}

struct Point {
    var x = 0
    var y = 0
}

func move(_ point: inout Point, dx: Int) {
    point.x += dx
}

func shout(_ text: inout String) {
    text = text.uppercased() + "!"
}

func doubleAll(_ values: inout [Int]) {
    for index in values.indices {
        values[index] *= 2
    }
}

func fill(_ values: inout [Int], from count: Int) {
    guard count > 0 else { return }
    values.append(count)
    fill(&values, from: count - 1)
}

func takeFirst(_ values: inout [Int]) -> Int? {
    if values.isEmpty {
        return nil
    }
    return values.removeFirst()
}

struct Counter {
    var hits = 0

    func record(into log: inout [String], _ name: String) {
        log.append("\(name) \(hits)")
    }

    func recordTwice(into log: inout [String]) {
        record(into: &log, "first")
        record(into: &log, "second")
    }
}

var total = 10
var point = Point()
var list = [1, 2, 3]
var counts: [String: Int] = [:]
var points = [Point(), Point(x: 5, y: 5)]
var maybe: Int? = 3

bump(&total)
bump(&total, by: 5)
print(total)
bump(&point.x, by: 3)
print(point.x, point.y)
bump(&list[1], by: 40)
print(list)
bump(&counts["a", default: 0])
bump(&counts["a", default: 0], by: 2)
print(counts["a"] ?? -1, counts.count)
print(appendTwice(&list, 9), list)
bump(&points[1].y, by: 10)
print(points[1].y)
bump(&maybe!)
print(maybe ?? 0)
move(&point, dx: 7)
print(point.x)
print(takeFirst(&list) ?? -1, list)
doubleAll(&list)
print(list)

var word = "hi"
shout(&word)
print(word)

var filled: [Int] = []
fill(&filled, from: 4)
print(filled)

var log: [String] = []
let counter = Counter(hits: 2)
counter.record(into: &log, "a")
counter.recordTwice(into: &log)
print(log)

func localPlaces() {
    var local = 1
    bump(&local)
    bump(&local, by: local)
    print(local)
    var grid = [[1, 2], [3, 4]]
    bump(&grid[1][0], by: 100)
    print(grid)
}

localPlaces()
