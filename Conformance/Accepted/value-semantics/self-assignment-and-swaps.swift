struct Cell {
    var value: Int
    var neighbors: [Int]
}
var numbers = [1, 2, 3]
numbers[0] = numbers[0]
numbers[1] = numbers[2]
numbers[2] = numbers[0] + numbers[1]
print(numbers)
var cells = [Cell(value: 1, neighbors: [10]), Cell(value: 2, neighbors: [20])]
cells[0] = cells[1]
cells[0].value = 50
cells[1].neighbors.append(21)
print(cells[0].value, cells[0].neighbors, cells[1].value, cells[1].neighbors)
let held = cells[0]
cells[0] = cells[1]
cells[1] = held
print(cells[0].value, cells[0].neighbors, cells[1].value, cells[1].neighbors)
var x = Cell(value: 5, neighbors: [])
x = Cell(value: x.value, neighbors: x.neighbors)
x = Cell(value: x.value + 1, neighbors: x.neighbors)
print(x.value)
var matrix = [[1, 2], [3, 4]]
matrix[0] = matrix[1]
matrix[1][0] = 99
print(matrix)
matrix[0][1] = matrix[1][0] + matrix[1][1]
print(matrix)
var text = "ab"
text = text + text

print(text)
