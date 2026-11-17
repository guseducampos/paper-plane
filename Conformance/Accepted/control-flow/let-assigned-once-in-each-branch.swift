enum Kind {
    case small, medium, large
}

struct Box {
    var label = "box"
}

func describe(_ kind: Kind, count: Int) -> String {
    let name: String
    switch kind {
    case .small:
        name = "small"
    case .medium:
        let doubled = count * 2
        name = "medium \(doubled)"
    case .large:
        if count > 10 {
            return "huge"
        }
        name = "large"
    }
    return name + "!"
}

func grade(_ score: Int) -> String {
    let letter: String
    if score >= 90 {
        letter = "A"
    } else if score >= 80 {
        letter = "B"
    } else {
        letter = "C"
    }
    return letter
}

func pick(_ flag: Bool) -> [Box] {
    var boxes: [Box]
    if flag {
        boxes = [Box(label: "one")]
    } else {
        boxes = []
    }
    boxes.append(Box())
    return boxes
}

func parse(_ text: String) throws -> Int {
    let value: Int
    if let number = Int(text) {
        value = number
    } else {
        throw ParseError.notANumber
    }
    return value * 10
}

enum ParseError: Error {
    case notANumber
}

func captured(_ n: Int) -> () -> Int {
    let base: Int
    switch n {
    case 0: base = 100
    default: base = n
    }
    return { base + 1 }
}

let name = "outer"
func shadowing(_ flag: Bool) -> String {
    let name: String
    if flag { name = "inner" } else { name = "other" }
    return name
}

print(describe(.small, count: 1))
print(describe(.medium, count: 4))
print(describe(.large, count: 3))
print(describe(.large, count: 30))
print(grade(95), grade(85), grade(10))
print(pick(true).map(\.label), pick(false).map(\.label))
print(try parse("7"))
do {
    _ = try parse("x")
} catch {
    print("failed")
}
print(captured(0)(), captured(5)())
print(shadowing(true), shadowing(false), name)
for index in 0..<3 {
    let word: String
    switch index {
    case 0: word = "zero"
    case 1: word = "one"
    default: word = "many"
    }
    print(word)
}
