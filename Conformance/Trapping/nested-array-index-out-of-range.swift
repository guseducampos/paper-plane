let grid = [[1, 2, 3], [4, 5, 6]]
func cell(_ row: Int, _ column: Int) -> Int {
    return grid[row][column]
}
print("reading grid")
print(cell(1, 2))
print(cell(0, 0))
print(cell(1, 3))
print("unreachable")
