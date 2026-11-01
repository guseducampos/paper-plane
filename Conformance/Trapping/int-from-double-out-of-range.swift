func convert(_ value: Double) -> Int {
    return Int(value)
}
print("converting")
print(convert(1e18))
print(convert(-1e18))
print(convert(1e19))
print("unreachable")
