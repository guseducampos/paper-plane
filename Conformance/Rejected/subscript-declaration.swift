struct Grid {
    var cells: [Int]
    subscript(index: Int) -> Int {
        return cells[index]
    }
}
print(Grid(cells: [1, 2])[1])
