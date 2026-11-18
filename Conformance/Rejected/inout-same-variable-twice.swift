func pair(_ first: inout Int, _ second: inout Int) {
    first += second
}

var a = 1
pair(&a, &a)
print(a)
