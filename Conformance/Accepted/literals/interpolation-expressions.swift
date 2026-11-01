let a = 7
let b = 3
let name = "Ada"
let ratio = 2.5
let flag = true
let maybe: Int? = nil
let present: Int? = 5
let list = [1, 2, 3]
print("sum \(a + b) difference \(a - b) product \(a * b)")
print("quotient \(a / b) remainder \(a % b) real \(Double(a) / Double(b))")
print("comparison \(a > b) and \(a == b)")
print("ternary \(a > b ? "bigger" : "smaller")")
print("nested \("inner \(name.uppercased())")")
print("call \(max(a, b)) \(min(a, b)) \(abs(-a))")
print("double \(ratio) bool \(flag) string \(name)")
print("optional \(maybe) and \(present)")
print("array \(list) count \(list.count) first \(list.first)")
print("coalesce \(maybe ?? -1)")
print("literal \(42) \(1.5) \("text") \(false)")
print("escaped quote \("\"quoted\"")")
print("\(a)\(b)\(name)")
print("no interpolation \\(a)")
print("length \(name.count + 1)")
