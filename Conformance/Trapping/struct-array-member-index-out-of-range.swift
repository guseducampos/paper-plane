struct Row {
    var cells: [Int]
}
struct Table {
    var rows: [Row]
    mutating func set(_ row: Int, _ column: Int, _ value: Int) {
        rows[row].cells[column] = value
    }
}
var table = Table(rows: [Row(cells: [0, 0]), Row(cells: [0, 0])])
print("setting")
table.set(1, 1, 5)
print(table.rows[1].cells)
table.set(1, 2, 6)
print("unreachable")
