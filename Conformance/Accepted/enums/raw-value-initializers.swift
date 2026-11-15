enum Op: String {
    case add = "+"
    case subtract = "-"
    case multiply = "×"
    case divide
    case accent = "é"
}

enum Level: Int, CaseIterable {
    case low
    case medium = 5
    case high
    case negative = -3
}

for key in ["+", "-", "×", "divide", "÷", "", "add", "x\u{0301}", "e\u{0301}", "é"] {
    if let op = Op(rawValue: key) {
        print(key, op.rawValue)
    } else {
        print(key, "nil")
    }
}
for value in [0, 1, 5, 6, 7, -3, 9223372036854775807] {
    print(value, Level(rawValue: value)?.rawValue ?? 99)
}
let fallback = Op(rawValue: "?") ?? .add
print(fallback.rawValue)

func parse(_ text: String) -> Op? {
    guard let op = Op(rawValue: text) else {
        return nil
    }
    return op
}

print(parse("-") == .subtract, parse("*") == nil)
let ops = ["+", "?", "divide"].compactMap { Op(rawValue: $0) }
print(ops.count, ops.map { $0.rawValue })
print(Level.allCases.compactMap { Level(rawValue: $0.rawValue + 1) }.map { $0.rawValue })
