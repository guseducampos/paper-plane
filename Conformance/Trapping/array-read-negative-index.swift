func read(_ values: [Int], _ index: Int) -> Int {
    return values[index]
}
let data = [1, 2, 3]
print("reading")
print(read(data, 0))
print(read(data, 3 - 4))
print("unreachable")
