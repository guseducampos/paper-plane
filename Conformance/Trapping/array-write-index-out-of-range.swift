func store(_ values: [Int], _ index: Int, _ value: Int) -> [Int] {
    var copy = values
    copy[index] = value
    return copy
}
let data = [1, 2, 3]
print("writing")
print(store(data, 2, 30))
print(store(data, 3, 40))
print("unreachable")
