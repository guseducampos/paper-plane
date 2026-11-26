print(min(3, 1, 2), max(3, 1, 2))
print(min(5, 4, 3, 2, 1), max(1, 2, 3, 4, 5))
print(min(2.5, 1.5, 3.5), max(2.5, 1.5, 3.5, 9.5, -1.0))
print(min(7, 7, 7), max(-1, -1, -1))
print(min(Double.nan, 1.0, 2.0), max(Double.nan, 1.0, 2.0))
print(min(1.0, Double.nan, 2.0), max(1.0, Double.nan, 2.0))
print(min(1.0, 2.0, Double.nan), max(1.0, 2.0, Double.nan))
print(min(1.0, 2.0, 3.0, Double.nan), max(1.0, 2.0, 3.0, Double.nan))
print(min(0.0, -0.0, 0.0), max(-0.0, 0.0, -0.0), min(-0.0, 0.0, -0.0), max(0.0, -0.0, 0.0))
print(min(Int.max, 0, Int.min), max(Int.max, 0, Int.min))
let low = 3
let high = 9
print(min(max(15, low, 1), high, 100), max(min(1, low, high), 0, -5))
print(max(1, 2, 3) + min(4, 5, 6) * abs(-2))
func order(_ label: String, _ value: Int) -> Int {
    print("evaluated", label)
    return value
}
print(min(order("a", 3), order("b", 1), order("c", 2), order("d", 0)))
print(max(order("a", 3), order("b", 1), order("c", 2)))
let values = [4, 8, 15, 16, 23, 42]
print(min(values[0], values[3], values[5]), max(values[0], values[3], values[5], values.count))
