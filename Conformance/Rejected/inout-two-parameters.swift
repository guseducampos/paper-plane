func swapPair(_ first: inout Int, _ second: inout Int) {
    let held = first
    first = second
    second = held
}

var a = 1
var b = 2
swapPair(&a, &b)
print(a, b)
