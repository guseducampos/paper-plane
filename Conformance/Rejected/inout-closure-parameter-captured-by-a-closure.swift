let addEach: (inout Int) -> Void = { value in
    [1, 2].forEach { value += $0 }
}
var total = 0
addEach(&total)
print(total)
