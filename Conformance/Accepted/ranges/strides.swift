for value in stride(from: 0, to: 10, by: 3) {
    print("to", value)
}
for value in stride(from: 10, through: 0, by: -5) {
    print("through", value)
}
print(Array(stride(from: 1, through: 9, by: 2)), Array(stride(from: 5, to: 5, by: 1)), Array(stride(from: 5, through: 5, by: 1)))
print(Array(stride(from: 3, to: 0, by: -1)), Array(stride(from: 0, through: 3, by: -1)), Array(stride(from: 0, to: 7, by: 7)))
var collected: [Int] = []
for value in stride(from: 0, through: 20, by: 4) {
    if value == 8 { continue }
    if value > 15 { break }
    collected.append(value)
}
print(collected)
for value in stride(from: Int.max - 2, through: Int.max, by: 2) {
    print("near max", value)
}
for value in stride(from: Int.max - 1, to: Int.max, by: 5) {
    print("saturates below", value)
}
for value in stride(from: Int.max - 1, through: Int.max, by: 5) {
    print("saturates through", value)
}
for value in stride(from: Int.min + 1, through: Int.min, by: -7) {
    print("saturates down", value)
}
