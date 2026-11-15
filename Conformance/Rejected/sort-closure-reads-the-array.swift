func reorder() {
    var values = [3, 1, 2]
    values.sort { _, _ in values.isEmpty }
    print(values)
}
reorder()
