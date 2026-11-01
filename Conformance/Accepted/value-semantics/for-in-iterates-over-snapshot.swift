var numbers = [1, 2, 3]
var visited = 0
for number in numbers {
    numbers.append(number * 10)
    visited += 1
}
print(visited, numbers)
var shrinking = [1, 2, 3, 4]
var seen: [Int] = []
for value in shrinking {
    seen.append(value)
    if !shrinking.isEmpty {
        shrinking.removeLast()
    }
}
print(seen, shrinking)
var mutating = [1, 2, 3]
var sum = 0
for value in mutating {
    mutating[0] = 100
    sum += value
}
print(sum, mutating)
struct Item {
    var n: Int
}
var items = [Item(n: 1), Item(n: 2)]
for item in items {
    items[0].n += item.n
}
print(items[0].n, items[1].n)
var matrix = [[1, 2], [3, 4]]
for row in matrix {
    matrix[1][0] = 0
    print(row)
}
print(matrix)
