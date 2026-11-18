func trace(_ label: String, _ value: Int) -> Int {
    print("evaluate", label)
    return value
}

func add(_ first: Int, _ value: inout Int) {
    value += first
}

func scale(_ value: inout Int, _ factor: Int) {
    value *= factor
}

func between(_ first: Int, _ value: inout Int, _ last: Int) {
    value += first * 10 + last
}

var numbers = [10, 20, 30]
add(trace("first", 1), &numbers[trace("index", 1)])
print(numbers)
var table: [String: Int] = [:]
add(trace("amount", 2), &table[String(repeating: "k", count: trace("key", 1)), default: 0])
print(table["k"] ?? -1)
scale(&numbers[trace("place", 2)], trace("factor", 3))
print(numbers)
between(trace("before", 1), &numbers[trace("slot", 0)], trace("after", 2))
print(numbers)
