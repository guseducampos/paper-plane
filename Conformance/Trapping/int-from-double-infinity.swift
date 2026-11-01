func divide(_ a: Double, _ b: Double) -> Double {
    return a / b
}
let infinity = divide(1.0, 0.0)
print("converting", infinity)
print(Int(divide(9.0, 3.0)))
print(Int(infinity))
print("unreachable")
