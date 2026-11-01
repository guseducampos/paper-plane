func increment(_ x: Int) -> Int {
    return x + 1
}
func square(_ x: Int) -> Int {
    return x * x
}
func apply(_ f: (Int) -> Int, to value: Int) -> Int {
    return f(value)
}
func applyTwice(_ f: (Int) -> Int, _ value: Int) -> Int {
    return f(f(value))
}
func chooser(_ useSquare: Bool) -> (Int) -> Int {
    if useSquare {
        return square
    }
    return increment
}
let stored = increment
print(stored(1))
print(apply(square, to: 5))
print(applyTwice(increment, 0))
print(applyTwice(square, 3))
print(chooser(true)(6), chooser(false)(6))
let table: [(Int) -> Int] = [increment, square, increment]
var value = 2
for f in table {
    value = f(value)
    print(value)
}
var current: (Int) -> Int = increment
print(current(10))
current = square
print(current(10))
func sumWith(_ f: (Int) -> Int, upTo n: Int) -> Int {
    var total = 0
    for i in 1...n {
        total += f(i)
    }
    return total
}
print(sumWith(square, upTo: 4), sumWith(increment, upTo: 4))
let greeting: (String, Int) -> String = { name, times in
    return "\(name)\(times)"
}
print(greeting("n", 2))
