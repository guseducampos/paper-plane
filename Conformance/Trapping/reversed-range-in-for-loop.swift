func sumRange(_ low: Int, _ high: Int) -> Int {
    var total = 0
    for i in low..<high {
        total += i
    }
    return total
}
print("summing")
print(sumRange(1, 5))
print(sumRange(3, 3))
print(sumRange(5, 1))
print("unreachable")
