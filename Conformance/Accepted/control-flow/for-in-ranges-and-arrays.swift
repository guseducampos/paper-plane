for i in 0..<3 {
    print("half-open", i)
}
for i in 1...3 {
    print("closed", i)
}
for i in 0..<0 {
    print("never", i)
}
for i in 3...3 {
    print("single", i)
}
for i in -3 ... -1 {
    print("negative", i)
}
for name in ["x", "y", "z"] {
    print("name", name)
}
let empty: [Int] = []
for value in empty {
    print("never", value)
}
let lower = 2
let upper = 5
var sum = 0
for i in lower..<upper {
    sum += i
}
print(sum)
var product = 1
for i in lower...upper {
    product *= i
}
print(product)
for flag in [true, false] {
    print(flag)
}
var written = 0
for _ in 0..<4 {
    written += 2
}
print(written)
