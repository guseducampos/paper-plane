struct Point {
    var x: Int
    var y: Int
}

enum Mode {
    case on
    case off
}

func describe<T: Sendable>(_ value: T) -> String {
    "\(value)"
}

func wrap<T: Sendable>(_ values: [T]) -> [T] {
    values + values
}

print(describe(Point(x: 1, y: 2)))
print(describe(Mode.on))
print(describe("text"))
print(wrap([1, 2]))
print(wrap([Point(x: 0, y: 0)]).count)
