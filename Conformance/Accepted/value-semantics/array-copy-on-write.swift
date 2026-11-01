var a = [1, 2, 3]
var b = a
b.append(4)
print(a, b)
a[0] = 100
print(a, b)
b[1] = 200
print(a, b)
let c = a
a.removeLast()
print(a, c)
var d = c
d[0] = 7
d[2] = 9
print(c, d)
var strings = ["x"]
var moreStrings = strings
moreStrings.append("y")
strings.append("z")
print(strings, moreStrings)
var empty: [Int] = []
var copy = empty
copy.append(1)
print(empty, copy)
func appended(_ values: [Int], _ extra: Int) -> [Int] {
    var local = values
    local.append(extra)
    return local
}
let original = [1]
let extended = appended(original, 2)
print(original, extended)
var chain = [0]
var copies: [[Int]] = []
for i in 1...3 {
    chain.append(i)
    copies.append(chain)
}
print(copies, chain)
