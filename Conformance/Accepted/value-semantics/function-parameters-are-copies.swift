struct Box {
    var value: Int
    var tags: [String]
}
func modified(_ box: Box) -> Box {
    var local = box
    local.value += 100
    local.tags.append("changed")
    return local
}
func consume(_ box: Box) -> Int {
    var local = box
    local.value = 0
    local.tags = []
    return local.value + local.tags.count
}
func rewrite(_ values: [Int]) -> Int {
    var local = values
    local[0] = -1
    local.append(5)
    var total = 0
    for value in local {
        total += value
    }
    return total
}
func shadowedParameter(_ box: Box) -> Int {
    var box = box
    box.value *= 2
    return box.value
}
let original = Box(value: 1, tags: ["a"])
let result = modified(original)
print(original.value, original.tags)
print(result.value, result.tags)
print(consume(original), original.value, original.tags)
let numbers = [1, 2, 3]
print(rewrite(numbers), numbers)
print(shadowedParameter(original), original.value)
let again = modified(result)
print(result.value, again.value, result.tags.count, again.tags.count)
