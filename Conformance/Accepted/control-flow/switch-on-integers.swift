func describe(_ n: Int) -> String {
    switch n {
    case 0:
        return "zero"
    case 1, 3, 5, 7, 9:
        return "small odd"
    case 2, 4, 6, 8:
        return "small even"
    case 10..<20:
        return "teens"
    case 20...99:
        return "two digits"
    case -9 ... -1:
        return "small negative"
    default:
        return "other"
    }
}
for n in [0, 1, 2, 9, 10, 19, 20, 99, 100, -1, -9, -10, 4] {
    print(n, describe(n))
}
func bucket(_ n: Int) -> Int {
    switch n {
    case 0..<10:
        return 1
    case 5..<15:
        return 2
    default:
        return 3
    }
}
print(bucket(7), bucket(12), bucket(20))
var total = 0
for i in 0..<10 {
    switch i % 3 {
    case 0:
        total += 1
    case 1:
        total += 10
    default:
        total += 100
    }
}
print(total)
