let some: Int? = 5
let none: Int? = nil
print(some == nil, none == nil, some != nil, none != nil)
print(some == 5, some == 6, none == 5, none != 5)
let other: Int? = 5
print(some == other, some == none, none == none)
let text: String? = "a"
print(text == "a", text == "b", text == nil)
let flag: Bool? = false
print(flag == false, flag == true, flag == nil)
let real: Double? = 0.5
print(real == 0.5, real == nil)
func find(_ values: [Int], _ target: Int) -> Int? {
    var index = 0
    while index < values.count {
        if values[index] == target {
            return index
        }
        index += 1
    }
    return nil
}
print(find([4, 5, 6], 6) == 2, find([4, 5, 6], 7) == nil)
print(find([], 1) == nil, find([1], 1) == 0)
if find([4, 5, 6], 5) != nil {
    print("found 5")
}
if find([4, 5, 6], 9) == nil {
    print("missing 9")
}
