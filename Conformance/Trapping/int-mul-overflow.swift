func multiply(_ a: Int, _ b: Int) -> Int {
    return a * b
}
print("before overflow")
print(multiply(3037000499, 3037000499))
print(multiply(3037000500, 3037000500))
print("unreachable")
