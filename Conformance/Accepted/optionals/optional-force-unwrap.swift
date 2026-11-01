struct Wrapper {
    var value: Int?
    var name: String?
}
let present: Int? = 41
print(present! + 1)
print(present! * present!)
let wrapper = Wrapper(value: 7, name: "w")
print(wrapper.value! + 1, wrapper.name!.uppercased())
var numbers: [Int?] = [1, 2, 3]
print(numbers[0]! + numbers[2]!)
numbers[1] = numbers[0]! + 10
print(numbers[1]!)
let words = ["x", "yy"]
print(words.first!, words.last!.count)
func lookup(_ key: String) -> Int? {
    switch key {
    case "one": return 1
    case "two": return 2
    default: return nil
    }
}
print(lookup("one")! + lookup("two")!)
var accumulator = 0
for key in ["one", "two", "one"] {
    accumulator += lookup(key)!
}
print(accumulator)
let nested: Int?? = 9
print(nested!!)
print(nested! ?? 0)
let big: Double? = 2.5
print(big! * 2)
