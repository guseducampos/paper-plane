let numbers = [3, 1, 4, 1, 5, 9, 2, 6]
print(numbers.contains(4), numbers.contains(7), numbers.contains(-1))
let words = ["alpha", "beta", ""]
print(words.contains("beta"), words.contains("Beta"), words.contains(""), words.contains("gamma"))
let doubles = [0.5, 1.5, 2.5]
print(doubles.contains(1.5), doubles.contains(1.0), doubles.contains(0.1 + 0.4))
let empty: [Int] = []
print(empty.contains(0))
let flags = [true, true]
print(flags.contains(true), flags.contains(false))
let optionals: [Int?] = [1, nil, 3]
print(optionals.contains(nil), optionals.contains(3), optionals.contains(2))
func hasDuplicate(_ values: [Int]) -> Bool {
    var seen: [Int] = []
    for value in values {
        if seen.contains(value) {
            return true
        }
        seen.append(value)
    }
    return false
}
print(hasDuplicate(numbers), hasDuplicate([1, 2, 3]), hasDuplicate([]))
var unique: [String] = []
for word in ["x", "y", "x", "z", "y"] {
    if !unique.contains(word) {
        unique.append(word)
    }
}
print(unique)
