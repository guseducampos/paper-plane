func subtract(_ a: Int, _ b: Int) -> Int {
    return a - b
}
print("before overflow")
print(subtract(-9223372036854775807, 1))
print(subtract(-9223372036854775808, 1))
print("unreachable")
