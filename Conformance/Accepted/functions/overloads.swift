func describe(_ value: Int) -> String {
    return "int \(value)"
}
func describe(_ value: Double) -> String {
    return "double \(value)"
}
func describe(_ value: String) -> String {
    return "string \(value)"
}
func describe(_ value: Bool) -> String {
    return "bool \(value)"
}
func describe(_ value: [Int]) -> String {
    return "array \(value.count)"
}
func combine(first: Int, second: Int) -> Int {
    return first + second
}
func combine(first: String, second: String) -> String {
    return first + second
}
func combine(_ first: Int, _ second: Int) -> Int {
    return first * second
}
func area(width: Int) -> Int {
    return width * width
}
func area(width: Int, height: Int) -> Int {
    return width * height
}
print(describe(1))
print(describe(1.5))
print(describe("one"))
print(describe(true))
print(describe([1, 2]))
let whole = 3
let real = 3.0
print(describe(whole))
print(describe(real))
print(describe(whole + 1))
print(describe(real + 1))
print(describe(Double(whole)))
print(combine(first: 2, second: 3))
print(combine(first: "a", second: "b"))
print(combine(2, 3))
print(area(width: 4))
print(area(width: 4, height: 5))
