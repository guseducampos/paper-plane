func trace(_ label: String, _ value: Int) -> Int {
    print("evaluate", label)
    return value
}

func add(_ value: inout Int, _ first: Int, _ second: Int) {
    print("call with", value)
    value += first + second
}

var numbers = [10, 20, 30]
add(&numbers[trace("index", 1)], trace("first", 1), trace("second", numbers.count))
print(numbers)

var table: [String: Int] = ["a": 1]
add(&table[String(repeating: "b", count: trace("key", 1)), default: 5], trace("count", table.count), 0)
print(table["b"] ?? -1, table.count)

struct Score {
    var points = 0

    func scaled(_ value: inout Int, by factor: Int) -> Int {
        value *= factor
        return value + points
    }
}

func makeScore() -> Score {
    print("make score")
    return Score(points: 7)
}

var value = 3
print(makeScore().scaled(&value, by: trace("factor", 2)), value)

enum Failure: Error {
    case tooBig
}

func grow(_ value: inout Int) throws {
    value += 100
    if value > 150 {
        throw Failure.tooBig
    }
    value += 1
}

var size = 10
do {
    try grow(&size)
    print("grew", size)
    try grow(&size)
    print("grew again", size)
} catch {
    print("failed at", size)
}

struct Bag {
    var values = [1, 2, 3]

    func addFirst(_ value: inout Int) {
        value += values[0] * 10
        print("callee sees", values)
    }
}

var bag = Bag()
bag.addFirst(&bag.values[2])
print(bag.values)
bag.addFirst(&bag.values[0])
print(bag.values)
