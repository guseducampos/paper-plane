func sum(_ values: [Int], into total: inout Int) {
    values.forEach { total += $0 }
}

var total = 0
sum([1, 2, 3], into: &total)
print(total)
