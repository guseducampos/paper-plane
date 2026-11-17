struct Item: Equatable {
    let name: String
}

struct Box<Value> {
    let value: Value
}

func first<T>(_ items: [T]) -> T? {
    items.first
}

func pair<A, B>(_ a: A, _ b: B) -> String {
    "\(a) & \(b)"
}

func count<T: Equatable>(of target: T, in items: [T]) -> Int {
    var total = 0
    for item in items where item == target {
        total += 1
    }
    return total
}

func repeated<T>(_ value: T, times: Int) -> [T] {
    var result: [T] = []
    for _ in 0..<times {
        result.append(value)
    }
    return result
}

func fallback<T>(_ value: T?, or other: T) -> T {
    value ?? other
}

struct Counter {
    var total = 0

    mutating func add<T>(_ items: [T]) {
        total += items.count
    }

    func describe<T>(_ value: T) -> String {
        "\(total): \(value)"
    }
}

let names = ["a", "b"]
let numbers = [3, 4, 3]
print(first(names) ?? "none", first(numbers) ?? 0)
let empty: [Double] = []
print(first(empty) == nil)
print(pair(1, "x"), pair(true, 2.5))
print(count(of: 3, in: numbers), count(of: Item(name: "a"), in: [Item(name: "a"), Item(name: "b")]))
let box: Box<String> = Box(value: "inside")
print(first([box.value]) ?? "")
print(repeated("z", times: 3), repeated(7, times: 2))
let missing: Int? = nil
let present: String? = "s"
print(fallback(missing, or: 9), fallback(present, or: "t"))
var counter = Counter()
counter.add(names)
counter.add(numbers)
print(counter.describe(Item(name: "q").name), counter.total)
print(first([1.5, 2]) ?? 0, first([[1], [2]]) ?? [], pair([1], [true]))
