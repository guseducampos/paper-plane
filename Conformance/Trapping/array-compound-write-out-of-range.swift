func bump(_ values: [Int], _ index: Int) -> [Int] {
    var copy = values
    copy[index] += 1
    return copy
}
let data = [1, 2, 3]
print("bumping")
print(bump(data, 0))
print(bump(data, 5))
print("unreachable")
