func describe(_ value: Int?) -> String {
    guard let value = value else {
        return "missing"
    }
    guard value > 0 else {
        return "non-positive \(value)"
    }
    guard value < 100, value % 2 == 0 else {
        return "odd or huge \(value)"
    }
    return "good \(value)"
}
print(describe(nil))
print(describe(-4))
print(describe(0))
print(describe(7))
print(describe(200))
print(describe(42))
func firstEven(_ numbers: [Int]) -> Int {
    for number in numbers {
        guard number % 2 == 0 else {
            continue
        }
        return number
    }
    return -1
}
print(firstEven([1, 3, 5, 6, 8]))
print(firstEven([1, 3]))
print(firstEven([]))
