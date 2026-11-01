func repeatString(_ text: String, _ times: Int) -> String {
    var result = ""
    var i = 0
    while i < times {
        result += text
        i += 1
    }
    return result
}
for row in 1...4 {
    print(repeatString(" ", 4 - row) + repeatString("*", 2 * row - 1))
}
print(repeatString("ab", 3))
print(repeatString("ab", 0).isEmpty)
func countdown(_ from: Int) -> String {
    var result = ""
    for n in 0...from {
        let value = from - n
        result += String(value)
        if value > 0 {
            result += ","
        }
    }
    return result
}
print(countdown(5))
func padded(_ value: Int, width: Int) -> String {
    var text = String(value)
    while text.count < width {
        text = "0" + text
    }
    return text
}
print(padded(7, width: 3), padded(1234, width: 3), padded(0, width: 2))
func table(_ size: Int) {
    for a in 1...size {
        var line = ""
        for b in 1...size {
            line += padded(a * b, width: 2) + " "
        }
        print(line)
    }
}
table(4)
func bar(_ value: Int) -> String {
    return repeatString("#", value) + " " + String(value)
}
print(bar(3), bar(0), bar(5))
