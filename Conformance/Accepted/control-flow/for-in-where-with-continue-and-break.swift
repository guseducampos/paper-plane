func check(_ value: Int) -> Bool {
    print("check", value)
    return value % 2 == 0
}
for value in [1, 2, 3, 4, 5, 6, 7, 8] where check(value) {
    if value == 4 { continue }
    if value == 8 { break }
    print("body", value)
}
outer: for row in [1, 2, 3] where row != 2 {
    for column in [1, 2, 3] where column != row {
        if column == 3 { continue outer }
        print(row, column)
    }
}
