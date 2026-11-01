let dividends = [7, -7, 7, -7, 0, 1, -1]
let divisors = [2, 2, -2, -2, 5, 3, 3]
var index = 0
while index < dividends.count {
    let a = dividends[index]
    let b = divisors[index]
    print("\(a) / \(b) = \(a / b), \(a) % \(b) = \(a % b)")
    index += 1
}
print(10 / 3 * 3 + 10 % 3)
print(-9 / 4, -9 % 4)
print(9 / -4, 9 % -4)
print(1 / 2, 1 % 2)
print(0 / 7, 0 % 7)
