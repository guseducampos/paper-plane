let values = [10, 20, 30]
func read(_ index: Int) -> Int {
    return values[index]
}
print("reading")
print(read(0))
print(read(2))
print(read(values.count))
print("unreachable")
