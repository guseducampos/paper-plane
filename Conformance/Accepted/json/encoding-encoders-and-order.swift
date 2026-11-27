import SwiftUI

struct Point: Codable {
    let x: Int
    let y: Int
}

struct Settings {
    let encoder: JSONEncoder = {
        let made = JSONEncoder()
        made.outputFormatting = .sortedKeys
        made.keyEncodingStrategy = .convertToSnakeCase
        return made
    }()
    var label = "settings"
}

func makeEncoder(_ label: String) -> JSONEncoder {
    print("encoder", label)
    let encoder = JSONEncoder()
    encoder.outputFormatting = .sortedKeys
    return encoder
}

func makePoint(_ x: Int) -> Point {
    print("point", x)
    return Point(x: x, y: -x)
}

func size(_ value: Point) throws -> Int {
    try JSONEncoder().encode(value).count
}

func text(_ data: Data) -> String {
    String(decoding: data, as: UTF8.self)
}

do {
    print(text(try makeEncoder("first").encode(makePoint(1))))

    let shared = JSONEncoder()
    let alias = shared
    alias.outputFormatting = [.sortedKeys, .prettyPrinted]
    print(text(try shared.encode(Point(x: 2, y: 3))))

    let settings = Settings()
    let copy = settings
    print(text(try copy.encoder.encode(["camelCase": 1])))

    var points: [Point] = []
    var total = 0
    for index in 0..<40 {
        points.append(Point(x: index, y: index * 2))
        total += try JSONEncoder().encode(points).count
    }
    print(total)

    let sorted = makeEncoder("loop")
    var lines: [String] = []
    for point in points.prefix(3) {
        lines.append(text(try sorted.encode(point)))
    }
    print(lines)

    let grid = (0..<30).map { row in (0..<30).map { Point(x: row, y: $0) } }
    let gridData = try sorted.encode(grid)
    print(gridData.count)
    let back = try JSONDecoder().decode([[Point]].self, from: gridData)
    print(back.count, back[29][29].x, back[29][29].y)

    print(try size(Point(x: 100, y: 200)))
} catch {
    print("failed")
}
