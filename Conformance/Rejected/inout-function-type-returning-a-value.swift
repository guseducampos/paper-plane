let next: (inout Int) -> Int = { value in
    value += 1
    return value
}
var count = 0
print(next(&count))
