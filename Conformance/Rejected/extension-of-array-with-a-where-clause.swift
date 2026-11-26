extension Array where Element == Int {
    var total: Int { reduce(0, +) }
}
print([1, 2].total)
