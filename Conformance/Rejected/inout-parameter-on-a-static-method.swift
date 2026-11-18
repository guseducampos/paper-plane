enum Math {
    static func bump(_ value: inout Int) {
        value += 1
    }
}

var count = 0
Math.bump(&count)
print(count)
