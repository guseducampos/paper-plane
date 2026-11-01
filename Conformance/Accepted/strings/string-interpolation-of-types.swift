struct Point {
    var x: Int
    var y: Int
}
let point = Point(x: 3, y: -4)
let items = ["a", "b"]
let numbers = [1, 2, 3]
let doubles = [0.5, 2]
let flags = [true, false]
print("point \(point.x),\(point.y)")
print("sum \(point.x + point.y) product \(point.x * point.y)")
print("items \(items) numbers \(numbers) doubles \(doubles) flags \(flags)")
print("counts \(items.count) \(numbers.count)")
print("first \(items[0]) last \(numbers[numbers.count - 1])")
print("math \(Double(point.x) / 2) \(point.x / 2) \(point.y % 3)")
print("compare \(point.x > point.y) \(items[0] < items[1])")
print("upper \(items[0].uppercased())\(items[1].uppercased())")
print("empty [\(items.isEmpty ? "none" : "some")]")
let name: String? = nil
print("name \(name ?? "anonymous")")
print("a" + "\(1)" + "b" + "\(2.0)")
print("\(1)\(2)\(3)")
print("\("nested \("deep \(point.x)")")")
