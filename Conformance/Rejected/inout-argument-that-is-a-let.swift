func bump(_ value: inout Int) {
    value += 1
}

let count = 0
bump(&count)
print(count)
