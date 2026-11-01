func divide(_ a: Double, _ b: Double) -> Double {
    return a / b
}
let notANumber = divide(0.0, 0.0)
print("converting", notANumber)
print(Int(divide(9.0, 3.0)))
print(Int(notANumber))
print("unreachable")
