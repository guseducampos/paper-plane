func reset<T>(_ value: inout T, to other: T) {
    value = other
}

var number = 1
reset(&number, to: 2)
print(number)
