var grid = [[1, 2, 3], [4, 5, 6], [7, 8, 9]]
print(grid)
print(grid[1][2], grid[2][0], grid.count, grid[0].count)
grid[1][1] = 50
grid[0][2] += 30
grid[2][0] *= 2
print(grid)
grid.append([10, 11, 12])
grid[3].append(13)
print(grid.count, grid[3])
grid[0].append(4)
print(grid[0], grid[1])
var total = 0
for row in grid {
    for value in row {
        total += value
    }
}
print(total)
var diagonal = 0
var r = 0
while r < 3 {
    diagonal += grid[r][r]
    r += 1
}
print(diagonal)
var jagged: [[Int]] = []
var length = 0
while length < 4 {
    var row: [Int] = []
    var k = 0
    while k < length {
        row.append(k * length)
        k += 1
    }
    jagged.append(row)
    length += 1
}
print(jagged)
var cube = [[[0, 1], [2, 3]], [[4, 5], [6, 7]]]
cube[1][0][1] = 50
print(cube, cube[0][1][1] + cube[1][0][1])
let rowOfRows = [[["a"]], [["b", "c"], []]]
print(rowOfRows)
