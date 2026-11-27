import SwiftUI

struct Reading: Codable, Equatable {
    let value: Double
    let count: Int
}

let encoder = JSONEncoder()
encoder.outputFormatting = .sortedKeys

let doubles: [Double] = [
    0, -0.0, 1, -1, 1.5, 0.1, 0.2, 0.30000000000000004, 1.0 / 3.0, 100, 1e15, 1e16, 1e17, 1e21, 1e22, 1.5e300,
    1e-5, 1e-6, 1e-7, 123456789.123, 9007199254740993, 1.7976931348623157e308, 5e-324, 2.2250738585072014e-308,
    -123.456, 4.35, 0.000123, 12345678901234567890.0,
]
let integers = [0, 1, -1, Int.max, Int.min, 9007199254740993, 1_000_000]
let strings = [
    "", "plain", "quote \" inside", "back\\slash", "a/b", "line\nbreak", "tab\there", "return\rhere", "\u{1}\u{1F}\u{7F}",
    "é", "日本", "😀👍🏽", "\u{2028}\u{2029}", "\u{0}nul", "<html> & 'single'", "\u{8}\u{C}",
]

do {
    for value in doubles {
        print(String(decoding: try encoder.encode([value]), as: UTF8.self))
    }
    print(String(decoding: try encoder.encode(integers), as: UTF8.self))
    for text in strings {
        print(String(decoding: try encoder.encode(text), as: UTF8.self))
    }
    print(String(decoding: try encoder.encode(["k\"ey/\n": "v"]), as: UTF8.self))
    print(String(decoding: try encoder.encode(Reading(value: 2.0, count: 3)), as: UTF8.self))
    let readings = doubles.map { Reading(value: $0, count: 1) }
    let back = try JSONDecoder().decode([Reading].self, from: try encoder.encode(readings))
    var same = back.count == readings.count
    for index in back.indices where back[index] != readings[index] {
        same = false
    }
    print(same, back.count)
    let words = try JSONDecoder().decode([String].self, from: try encoder.encode(strings))
    print(words == strings)
} catch {
    print("failed")
}
