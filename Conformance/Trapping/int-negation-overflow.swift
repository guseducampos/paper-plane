func negate(_ value: Int) -> Int {
    return -value
}
print("before overflow")
print(negate(9223372036854775807))
print(negate(-9223372036854775808))
print("unreachable")
