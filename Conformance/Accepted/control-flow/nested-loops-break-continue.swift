for row in 1...4 {
    var line = ""
    for column in 1...4 {
        if column > row {
            break
        }
        if column % 2 == 0 {
            continue
        }
        line += "\(row * column) "
    }
    print(row, line)
}
var found = -1
for a in 1...20 {
    for b in a...20 {
        if a * a + b * b == 13 * 13 {
            found = a * 100 + b
            break
        }
    }
    if found >= 0 {
        break
    }
}
print(found)
var skipped = 0
for i in 0..<10 {
    if i % 3 != 0 {
        continue
    }
    skipped += i
}
print(skipped)
var whileLoopCount = 0
var outer = 0
while outer < 3 {
    outer += 1
    var inner = 0
    while true {
        inner += 1
        if inner >= outer {
            break
        }
    }
    whileLoopCount += inner
}
print(whileLoopCount)
