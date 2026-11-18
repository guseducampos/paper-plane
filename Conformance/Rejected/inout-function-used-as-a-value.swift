func bump(_ value: inout Int) {
    value += 1
}

let change = bump
var count = 0
change(&count)
print(count)
