func classify(_ n: Int) -> String {
    if n < 0 {
        return "negative"
    } else if n == 0 {
        return "zero"
    } else if n < 10 {
        return "small"
    } else {
        return "large"
    }
}
for n in [-5, 0, 3, 9, 10, 500] {
    print(n, classify(n))
}
let a = 4
let b = 9
if a < b, b < 10, a > 0 {
    print("all hold")
}
if a < b, b > 10 {
    print("unreachable")
} else {
    print("comma conditions fail together")
}
if !(a > b) && (a + b == 13) {
    print("negation and sum")
}
var count = 0
if count == 0 {
    count = 10
}
if count == 10 {
    count += 1
} else {
    count = -1
}
print(count)
