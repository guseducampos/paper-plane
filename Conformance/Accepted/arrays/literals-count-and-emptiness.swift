let empty: [Int] = []
let numbers = [10, 20, 30]
let words = ["a", "bb", "ccc"]
let doubles: [Double] = [1, 2.5, -3]
let inferredDoubles = [1.5, 2, 3]
let flags = [true, false, true]
let nested = [[1, 2], [], [3]]
print(empty, numbers, words, doubles, inferredDoubles, flags, nested)
print(empty.count, numbers.count, words.count, nested.count)
print(empty.isEmpty, numbers.isEmpty, nested[1].isEmpty, nested[0].isEmpty)
print(nested[0].count, nested[1].count, nested[2].count)
let repeated = [7, 7, 7]
print(repeated.count)
let strings: [String] = ["", " ", "x y"]
print(strings, strings.count)
let emptyStrings: [String] = []
let emptyNested: [[Int]] = []
print(emptyStrings, emptyNested, emptyNested.count)
print(numbers[0] + numbers[2], words[2] + words[0])
