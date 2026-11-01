let values: [Int?] = [1, nil, 3]
print(values)
print(values.count)
print(values[0], values[1])
print(values.first)
print(values.last)
let leadingNil: [Int?] = [nil, 2]
print(leadingNil.first)
let empty: [Int?] = []
print(empty.first)
var total = 0
var missing = 0
for value in values {
    if let value = value {
        total += value
    } else {
        missing += 1
    }
}
print(total, missing)
var filled: [Int?] = [nil, nil]
filled[0] = 5
filled.append(nil)
filled.append(8)
print(filled)
filled[1] = filled[0]
print(filled)
let names: [String?] = ["a", nil]
print(names)
let nestedOptional: [[Int]?] = [[1], nil, []]
print(nestedOptional)
print(nestedOptional[0]?.count)
print(nestedOptional[1]?.count)
print(nestedOptional[2]?.isEmpty)
let doubles: [Double?] = [1, nil]
print(doubles)
