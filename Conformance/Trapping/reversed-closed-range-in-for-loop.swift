func countUp(_ low: Int, _ high: Int) -> Int {
    var steps = 0
    for _ in low...high {
        steps += 1
    }
    return steps
}
print("counting")
print(countUp(1, 5))
print(countUp(4, 4))
print(countUp(5, 4))
print("unreachable")
